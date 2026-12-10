import 'architect_roof_drainage_painter.dart';
import 'architect_vector_scene.dart';
import '../../bim_editing/geometry/bim_contour_drafting_geometry.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
// === SECTION: TABLE OF CONTENTS ===
// 1. Committed Roof Planes 2D Painter (Hatch, Eaves Overhang Dashed Line, Ridge/Hip Edges, Slope Arrow & Badge)
// 2. Interactive Roof Drafting Preview (Rubber-band Polygon, Edge Dimensions, Snap Guides)

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/architect_line_style.dart';
import '../models/architect_project.dart';
import '../models/architect_elements.dart';
import '../models/architect_wall.dart';
import '../services/architect_roof_geometry.dart';
import '../services/architect_roof_tool.dart';
import '../services/architect_roof_junctions.dart';
import '../services/architect_service_geometry.dart';
import '../services/architect_pathway_geometry.dart';
import '../services/architect_terrain_composite.dart';
import 'architect_panel_roof_geometry.dart';
import 'architect_canvas_palette.dart';
import 'architect_line_pattern.dart';
import 'architect_path_solid.dart';
import 'architect_wall_geometry.dart';
import 'architect_wall_network.dart';

// ============================================================================
// MASTER ARCHITECT ROOF PAINTER HELPER LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_roof_painter_helper.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-ROOF-PLAN]   Committed Roof Planes 2D Painter
//   ↳ [SUB]        [TAG:ROOF_SUPPORT_UNDERLAY] Supporting wall contours and drafting guides
// [SEC-ROOF-DRAFT] [TAG:ROOF_DRAFT_PREVIEW] Roof polygon and snap guides
// ============================================================================


typedef RoofSupportGuides = ({
  List<(Offset, Offset)> bisectors,
  List<(Offset, Offset)> midPerpendiculars,
  List<Offset> intersections,
});

// === SECTION: [SEC-ROOF-PLAN] COMMITTED ROOF PLANES 2D PAINTER ===

class ArchitectRoofPainterHelper {
  static final _slopeIndicatorCenters = Expando<Offset>();
  static final _supportOutlines = Expando<({Path core, Path facade})>();
  static final _supportGuides = Expando<RoofSupportGuides>();

  /// Dashed overhead edges on the next floor below the roof, using the same
  /// cleaned footprints as its own plan and drawing shared ridges only once.
  static void paintOverhead({
    required Canvas canvas,
    required ArchitectProject project,
    required double scale,
    required Color color,
  }) {
    final elevations =
        project.storeys
            .where(
              (s) =>
                  s.elevation > project.activeStorey.elevation &&
                  s.roofs.isNotEmpty,
            )
            .map((s) => s.elevation)
            .toList()
          ..sort();
    if (elevations.isEmpty) return;
    final seen = <String>{};
    final pen = Paint()
      ..color = color.withValues(alpha: .65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / scale;
    for (final floor in project.storeys.where(
      (s) => s.elevation == elevations.first,
    )) {
      final junctions = ArchitectRoofJunctions.of(floor, project: project);
      for (final roof in floor.roofs) {
        architectDrawingSources(canvas, {roof.id}, 'roofOverhead');
        final footprint = roof.assembly.panels == null
            ? junctions.footprint(roof)
            : ArchitectPanelRoofGeometry.panelFootprint(
                floor,
                roof,
                project: project,
              );
        for (final contour in ArchitectPathSolid.contours(footprint)) {
          for (var i = 0; i < contour.length; i++) {
            final a = contour[i], b = contour[(i + 1) % contour.length];
            final keys = [
              for (final p in [a, b])
                '${(p.dx * 1e5).round()},${(p.dy * 1e5).round()}',
            ]..sort();
            if (!seen.add(keys.join(':'))) continue;
            _drawDashedLine(
              canvas,
              a,
              b,
              pen,
              dashLength: 6 / scale,
              gapLength: 4 / scale,
            );
          }
        }
      }
    }
  }

  // --- SUBSECTION: [TAG:ROOF_SUPPORT_UNDERLAY] Supporting wall contours and drafting guides ---
  /// Shows the outside face of the core and the finished facade below the roof.
  static void drawSupportingWallUnderlay({
    required Canvas canvas,
    required ArchitectProject project,
    required ArchitectCanvasPalette palette,
    required double scale,
  }) {
    final wallStorey = project.highestWallStorey;
    if (wallStorey == null || wallStorey.walls.isEmpty) return;

    final outlines = _supportOutlines[wallStorey.walls] ??=
        _buildSupportOutlines(wallStorey);
    final scope = ArchitectTextScope.current;
    final publication = scope?.publication == true;
    final patternUnit = publication ? scope!.denominator / 1000 : 2 / scale;
    final clip = publication
        ? null
        : canvas.getLocalClipBounds().inflate(2 / scale);
    final wallIds = wallStorey.walls
        .where((w) => !w.isParapet)
        .map((w) => w.id);
    void draw(
      Path path,
      String role,
      Color color,
      double width,
      double dashScale,
    ) {
      if (path.computeMetrics().isEmpty) return;
      architectDrawingSources(canvas, wallIds, role);
      final pen = Paint()
        ..color = palette.foreground(color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width;
      if (canvas is ArchitectVectorCanvas) {
        final pattern = ArchitectLineStyle.dashed.segmentsMm
            .map((v) => v * patternUnit * dashScale)
            .toList();
        canvas.drawStyledPath(
          path,
          pen,
          lineType: 'DASHED',
          dashPattern: pattern,
        );
      } else {
        canvas.drawPath(
          ArchitectLinePattern.path(
            path,
            ArchitectLineStyle.dashed,
            patternUnit * dashScale,
            visibleBounds: clip,
          ),
          pen,
        );
      }
    }

    draw(
      outlines.facade,
      'roofFacadeOutline',
      ArchitectPaperStyle.rule,
      publication ? .13 * patternUnit : .8 / scale,
      .65,
    );
    draw(
      outlines.core,
      'roofSupportCore',
      ArchitectPaperStyle.ink,
      publication ? .25 * patternUnit : 1.6 / scale,
      1,
    );

    if (!publication) {
      final guides = supportingWallGuidesOf(wallStorey);
      _paintSupportingWallGuides(
        canvas: canvas,
        guides: guides,
        palette: palette,
        scale: scale,
      );
    }
  }

  /// Cached supporting-wall roof construction guides (45° corner bisectors,
  /// mid-wall perpendiculars, and interior bisector intersections).
  static RoofSupportGuides supportingWallGuidesOf(ArchitectStorey storey) =>
      _supportGuides[storey.walls] ??= buildSupportingWallGuides(storey);

  /// Computes unobtrusive roof drafting construction guides from the exterior
  /// wall perimeter: 45° / corner angle bisectors, mid-wall perpendiculars, and
  /// interior bisector intersections (hip-ridge apex candidates).
  static RoofSupportGuides buildSupportingWallGuides(ArchitectStorey storey) {
    final walls = storey.walls.where((w) => !w.isParapet).toList();
    if (walls.isEmpty) {
      return (
        bisectors: const [],
        midPerpendiculars: const [],
        intersections: const [],
      );
    }
    final outerLoops = _exteriorPerimeterLoops(walls);
    final bisectors = <(Offset, Offset)>[];
    final midPerpendiculars = <(Offset, Offset)>[];
    final intersections = <Offset>[];

    for (final rawLoop in outerLoops) {
      final loop = _simplifyCollinearLoop(rawLoop);
      if (loop.length < 3) continue;
      final signedArea = _signedPolygonArea(loop);
      if (signedArea.abs() < 2.0) continue;
      final ccw = signedArea > 0;

      // Bounding box check to avoid tiny isolated wall stubs
      var minX = loop.first.dx, maxX = loop.first.dx;
      var minY = loop.first.dy, maxY = loop.first.dy;
      for (final p in loop) {
        if (p.dx < minX) minX = p.dx;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dy > maxY) maxY = p.dy;
      }
      if (math.min(maxX - minX, maxY - minY) < 1.0) continue;

      final loopBisectors = <(Offset, Offset)>[];
      for (var i = 0; i < loop.length; i++) {
        final prev = loop[(i - 1 + loop.length) % loop.length];
        final curr = loop[i];
        final next = loop[(i + 1) % loop.length];
        final inDelta = curr - prev;
        final outDelta = next - curr;
        if (inDelta.distance < 0.05 || outDelta.distance < 0.05) continue;
        final inUnit = inDelta / inDelta.distance;
        final outUnit = outDelta / outDelta.distance;
        final nPrev = ccw
            ? Offset(-inUnit.dy, inUnit.dx)
            : Offset(inUnit.dy, -inUnit.dx);
        final nNext = ccw
            ? Offset(-outUnit.dy, outUnit.dx)
            : Offset(outUnit.dy, -outUnit.dx);
        final sum = nPrev + nNext;
        if (sum.distance < 1e-4) continue;
        var dir = sum / sum.distance;
        if (!BimPolygonGeometry.contains(loop, curr + dir * 0.05)) {
          if (BimPolygonGeometry.contains(loop, curr - dir * 0.05)) {
            dir = -dir;
          } else {
            continue;
          }
        }
        final hit = _clipRayInsideLoop(curr, dir, loop);
        if (hit != null && (hit - curr).distance > 0.25) {
          loopBisectors.add((curr, hit));
        }
      }
      // Wavefront-trim bisectors at their earliest mutual collisions so hips
      // terminate cleanly at ridge apexes without criss-crossing the whole plan.
      final collisions = <({int i, int j, Offset pt, double di, double dj})>[];
      for (var i = 0; i < loopBisectors.length; i++) {
        final (a1, a2) = loopBisectors[i];
        final da = a2 - a1;
        final lenA = da.distance;
        for (var j = i + 1; j < loopBisectors.length; j++) {
          final (b1, b2) = loopBisectors[j];
          if ((a1 - b1).distance < 0.05) continue;
          final db = b2 - b1;
          final lenB = db.distance;
          final cross = da.dx * db.dy - da.dy * db.dx;
          if (cross.abs() < 1e-4) continue;
          final diff = b1 - a1;
          final ta = (diff.dx * db.dy - diff.dy * db.dx) / cross;
          final tb = (diff.dx * da.dy - diff.dy * da.dx) / cross;
          if (ta > 0.02 && ta < 0.98 && tb > 0.02 && tb < 0.98) {
            collisions.add((
              i: i,
              j: j,
              pt: a1 + da * ta,
              di: ta * lenA,
              dj: tb * lenB,
            ));
          }
        }
      }
      collisions.sort(
        (a, b) => math.max(a.di, a.dj).compareTo(math.max(b.di, b.dj)),
      );
      final trimmedLen = [
        for (final (a, b) in loopBisectors) (b - a).distance,
      ];
      for (final c in collisions) {
        if (c.di <= trimmedLen[c.i] + 1e-3 &&
            c.dj <= trimmedLen[c.j] + 1e-3) {
          trimmedLen[c.i] = math.min(trimmedLen[c.i], c.di);
          trimmedLen[c.j] = math.min(trimmedLen[c.j], c.dj);
          if (!intersections.any((p) => (p - c.pt).distance < 0.05)) {
            intersections.add(c.pt);
          }
        }
      }
      for (var i = 0; i < loopBisectors.length; i++) {
        final (a, b) = loopBisectors[i];
        final d = b - a;
        final len = d.distance;
        if (len > 1e-4 && trimmedLen[i] > 0.25) {
          bisectors.add((a, a + d * (trimmedLen[i] / len)));
        }
      }

      for (var i = 0; i < loop.length; i++) {
        final a = loop[i];
        final b = loop[(i + 1) % loop.length];
        final d = b - a;
        if (d.distance < 0.6) continue;
        final mid = (a + b) / 2.0;
        final u = d / d.distance;
        final dir = ccw ? Offset(-u.dy, u.dx) : Offset(u.dy, -u.dx);
        if (!BimPolygonGeometry.contains(loop, mid + dir * 0.05)) continue;
        final hit = _clipRayInsideLoop(mid, dir, loop);
        if (hit == null || (hit - mid).distance <= 0.25) continue;
        final duplicate = midPerpendiculars.any(
          (e) =>
              ((e.$1 - mid).distance < 0.05 && (e.$2 - hit).distance < 0.05) ||
              ((e.$1 - hit).distance < 0.05 && (e.$2 - mid).distance < 0.05),
        );
        if (!duplicate) {
          midPerpendiculars.add((mid, hit));
        }
      }
    }

    return (
      bisectors: bisectors,
      midPerpendiculars: midPerpendiculars,
      intersections: intersections,
    );
  }

  static void _paintSupportingWallGuides({
    required Canvas canvas,
    required RoofSupportGuides guides,
    required ArchitectCanvasPalette palette,
    required double scale,
  }) {
    if (guides.bisectors.isEmpty && guides.midPerpendiculars.isEmpty) return;

    final midPaint = Paint()
      ..color = palette
          .foreground(const Color(0xFF546E7A))
          .withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85 / scale;
    for (final (a, b) in guides.midPerpendiculars) {
      _drawDashedLine(
        canvas,
        a,
        b,
        midPaint,
        dashLength: 10 / scale,
        gapLength: 6 / scale,
      );
    }

    final bisectorPaint = Paint()
      ..color = palette
          .foreground(const Color(0xFF00838F))
          .withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9 / scale;
    for (final (a, b) in guides.bisectors) {
      _drawDashedLine(
        canvas,
        a,
        b,
        bisectorPaint,
        dashLength: 5 / scale,
        gapLength: 4 / scale,
      );
    }

    if (guides.intersections.isNotEmpty) {
      final markScale = math.max(scale, 60.0);
      final r = 3.2 / markScale;
      final markPaint = Paint()
        ..color = palette
            .foreground(const Color(0xFF00838F))
            .withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 / scale;
      for (final pt in guides.intersections) {
        canvas.drawLine(pt - Offset(r, 0), pt + Offset(r, 0), markPaint);
        canvas.drawLine(pt - Offset(0, r), pt + Offset(0, r), markPaint);
      }
    }
  }

  static List<List<Offset>> outerPerimeterLoops(List<ArchitectWall> walls) =>
      _outerContours(ArchitectWallNetwork.body(walls));

  static List<List<Offset>> _exteriorPerimeterLoops(
    List<ArchitectWall> walls,
  ) => outerPerimeterLoops(walls);

  static List<List<Offset>> _outerContours(Path footprint) {
    final loops = ArchitectPathSolid.contours(footprint);
    return [
      for (final loop in loops)
        if (!loops.any(
          (other) =>
              other != loop && BimPolygonGeometry.contains(other, loop.first),
        ))
          loop,
    ];
  }

  static List<Offset> _simplifyCollinearLoop(List<Offset> raw) {
    final deduped = <Offset>[];
    for (final pt in raw) {
      if (deduped.isEmpty || (deduped.last - pt).distance > 1e-4) {
        deduped.add(pt);
      }
    }
    if (deduped.length >= 2 && (deduped.first - deduped.last).distance < 1e-4) {
      deduped.removeLast();
    }
    if (deduped.length < 3) return deduped;

    final result = List<Offset>.from(deduped);
    var changed = true;
    while (changed && result.length >= 3) {
      changed = false;
      for (var i = 0; i < result.length; i++) {
        final prev = result[(i - 1 + result.length) % result.length];
        final curr = result[i];
        final next = result[(i + 1) % result.length];
        final d1 = curr - prev;
        final d2 = next - curr;
        final l1 = d1.distance;
        final l2 = d2.distance;
        if (l1 < 1e-4 || l2 < 1e-4) {
          result.removeAt(i);
          changed = true;
          break;
        }
        final cross = (d1.dx * d2.dy - d1.dy * d2.dx).abs() / (l1 * l2);
        final dot = d1.dx * d2.dx + d1.dy * d2.dy;
        if (cross < 1e-3 && dot > 0) {
          result.removeAt(i);
          changed = true;
          break;
        }
      }
    }
    return result;
  }

  static double _signedPolygonArea(List<Offset> loop) {
    var sum = 0.0;
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i];
      final b = loop[(i + 1) % loop.length];
      sum += a.dx * b.dy - b.dx * a.dy;
    }
    return sum * 0.5;
  }

  static Offset? _clipRayInsideLoop(
    Offset origin,
    Offset dir,
    List<Offset> loop,
  ) {
    double? bestT;
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i];
      final b = loop[(i + 1) % loop.length];
      final seg = b - a;
      final cross = dir.dx * seg.dy - dir.dy * seg.dx;
      if (cross.abs() < 1e-6) continue;
      final diff = a - origin;
      final t = (diff.dx * seg.dy - diff.dy * seg.dx) / cross;
      final s = (diff.dx * dir.dy - diff.dy * dir.dx) / cross;
      if (t > 0.05 && s >= -1e-4 && s <= 1.0 + 1e-4) {
        if (bestT == null || t < bestT) {
          final mid = origin + dir * (t * 0.5);
          if (BimPolygonGeometry.contains(loop, mid)) {
            bestT = t;
          }
        }
      }
    }
    return bestT == null ? null : origin + dir * bestT;
  }

  static ({Path core, Path facade}) _buildSupportOutlines(
    ArchitectStorey storey,
  ) {
    final walls = storey.walls.where((w) => !w.isParapet).toList();
    final core = Path();
    final facade = Path();
    final facadeLoops = _outerContours(ArchitectWallNetwork.body(walls));
    if (walls.every((w) => (w.thickness - w.coreThickness).abs() < 1e-6)) {
      for (final loop in facadeLoops) {
        core.addPolygon(loop, true);
      }
      return (core: core, facade: facade);
    }

    final coreLoops = _outerContours(
      ArchitectWallNetwork.body(
        walls,
        faceOffsets: {
          for (final wall in walls)
            wall.id: ArchitectWallGeometry.coreFaceOffsets(wall),
        },
      ),
    );
    for (final loop in coreLoops) {
      core.addPolygon(loop, true);
    }
    Iterable<(Offset, Offset)> edges(List<Offset> loop) sync* {
      for (var i = 0; i < loop.length; i++) {
        yield (loop[i], loop[(i + 1) % loop.length]);
      }
    }

    final coreEdges = coreLoops.expand(edges).toList();
    for (final loop in facadeLoops) {
      Offset? previous;
      for (final (a, b) in edges(loop)) {
        for (final (start, end) in _exposedFacadeEdge(a, b, coreEdges)) {
          if (previous == null || (previous - start).distance > 1e-5) {
            facade.moveTo(start.dx, start.dy);
          }
          facade.lineTo(end.dx, end.dy);
          previous = end;
        }
      }
    }
    return (core: core, facade: facade);
  }

  /// Keep just the portions of the facade edge that differ from the core.
  static Iterable<(Offset, Offset)> _exposedFacadeEdge(
    Offset a,
    Offset b,
    List<(Offset, Offset)> coreEdges,
  ) sync* {
    const tolerance = 1e-5;
    final delta = b - a;
    final length = delta.distance;
    if (length < tolerance) return;
    final axis = delta / length;
    final shared = <(double, double)>[];
    for (final (c, d) in coreEdges) {
      if (BimLineGeometry.cross(axis, c - a).abs() > tolerance ||
          BimLineGeometry.cross(axis, d - a).abs() > tolerance) {
        continue;
      }
      final start = BimLineGeometry.dot(axis, c - a);
      final end = BimLineGeometry.dot(axis, d - a);
      final lo = math.max(0.0, math.min(start, end));
      final hi = math.min(length, math.max(start, end));
      if (hi > lo) shared.add((lo, hi));
    }
    shared.sort((a, b) => a.$1.compareTo(b.$1));
    var cursor = 0.0;
    for (final (start, end) in shared) {
      if (start - cursor >= tolerance) {
        yield (a + axis * cursor, a + axis * start);
      }
      cursor = math.max(cursor, end);
    }
    if (length - cursor >= tolerance) yield (a + axis * cursor, b);
  }

  static void paintRoofs({
    required Canvas canvas,
    required ArchitectStorey storey,
    ArchitectProject? project,
    required double scale,
    required Set<String> selectedIds,
    bool isGhost = false,
    bool isLowerLevel = false,
  }) {
    if (storey.roofs.isEmpty) return;
    final junctions = ArchitectRoofJunctions.of(storey, project: project);
    final drawnEdges = <String>{};
    for (final roof in storey.roofs) {
      architectDrawingSources(canvas, {roof.id}, 'roof');
      if (roof.points.length < 3) continue;
      final isSelected =
          !isGhost && !isLowerLevel && selectedIds.contains(roof.id);
      final path = roof.assembly.panels != null
          ? ArchitectPanelRoofGeometry.panelFootprint(
              storey,
              roof,
              project: project,
            )
          : junctions.footprint(roof);
      if (path.getBounds().isEmpty) continue;

      if (project != null) {
        ArchitectRoofDrainagePainter.paint(
          canvas,
          project,
          storey,
          roof,
          scale,
        );
      }
      final topMat = roof.assembly.layers.firstOrNull?.material;
      final baseColor = switch (topMat) {
        ArchitectRoofMaterial.clayTiles => const Color(0xFFC85A32),
        ArchitectRoofMaterial.concreteTiles => const Color(0xFF78909C),
        ArchitectRoofMaterial.metalSeam ||
        ArchitectRoofMaterial.steel => const Color(0xFF546E7A),
        ArchitectRoofMaterial.bitumenShingles => const Color(0xFF6D4C41),
        ArchitectRoofMaterial.waterproofing => const Color(0xFF455A64),
        _ => const Color(0xFFC85A32),
      };

      // 2. Architectural roof hatch (tile course lines perpendicular to slope, or seam lines along slope)
      if (!isGhost && scale > 6.0) {
        canvas.save();
        canvas.clipPath(path);
        final bounds = roof.bounds;
        final diag = bounds.size.longestSide + 1.0;
        final center = bounds.center;
        final slopeDir = roof.slopeDirection;
        final isStandingSeam =
            topMat == ArchitectRoofMaterial.metalSeam ||
            roof.assembly.panels != null;
        final stepDir = isStandingSeam
            ? Offset(-slopeDir.dy, slopeDir.dx)
            : slopeDir;
        final lineDir = Offset(-stepDir.dy, stepDir.dx);
        final step =
            roof.assembly.panels?.module ?? (isStandingSeam ? 0.60 : 0.35);

        final hatchAlpha = isLowerLevel ? 0.12 : (isSelected ? 0.35 : 0.22);
        final hatchW = isLowerLevel ? 0.5 / scale : 0.8 / scale;
        final hatchPaint = Paint()
          ..color = baseColor.withValues(alpha: hatchAlpha)
          ..strokeWidth = hatchW
          ..style = PaintingStyle.stroke;

        final count = (diag / step).ceil();
        for (var i = -count; i <= count; i++) {
          final origin =
              (roof.assembly.panels != null ? roof.eavesEdge.$1 : center) +
              stepDir * (i * step);
          canvas.drawLine(
            origin - lineDir * diag,
            origin + lineDir * diag,
            hatchPaint,
          );
        }
        canvas.restore();
      }

      // 3. Dashed inner wall bearing line (showing eaves overhang projection)
      final bearing = ArchitectRoofGeometry.wallBearingLine(roof);
      if (bearing != null && !isGhost && !isLowerLevel) {
        canvas.save();
        canvas.clipPath(path);
        _drawDashedLine(
          canvas,
          bearing.$1,
          bearing.$2,
          Paint()
            ..color = baseColor.withValues(alpha: 0.55)
            ..strokeWidth = 1.1 / scale
            ..style = PaintingStyle.stroke,
          dashLength: 0.20,
          gapLength: 0.14,
        );
        canvas.restore();
      }

      // 3b. Mansard Knuckle Line (Пречупване на ската) & Handle
      if (roof.isMansard && !isGhost) {
        final knuckle = roof.knuckleSegment;
        if (knuckle != null) {
          canvas.save();
          canvas.clipPath(path);
          final knuckleColor = isSelected
              ? const Color(0xFF00E5FF)
              : baseColor.withValues(alpha: isLowerLevel ? 0.45 : 0.85);
          _drawDashedLine(
            canvas,
            knuckle.$1,
            knuckle.$2,
            Paint()
              ..color = knuckleColor
              ..strokeWidth = (isSelected ? 1.8 : 1.4) / scale
              ..strokeCap = StrokeCap.round
              ..style = PaintingStyle.stroke,
            dashLength: 0.25,
            gapLength: 0.15,
          );
          canvas.restore();

          // Interactive cyan handle at knuckle midpoint when selected
          if (isSelected) {
            final mid = roof.knuckleMidpoint ?? (knuckle.$1 + knuckle.$2) * 0.5;
            final draftingScale = math.max(scale, 40.0);
            final handleRadius = 6.0 / draftingScale;
            final haloRadius = 12.0 / draftingScale;

            // Soft cyan halo
            canvas.drawCircle(
              mid,
              haloRadius,
              Paint()
                ..color = const Color(0x3300E5FF)
                ..style = PaintingStyle.fill,
            );
            canvas.drawCircle(
              mid,
              haloRadius,
              Paint()
                ..color = const Color(0x8800E5FF)
                ..strokeWidth = 1.0 / draftingScale
                ..style = PaintingStyle.stroke,
            );

            // Solid cyan grab disc
            canvas.drawCircle(
              mid,
              handleRadius,
              Paint()
                ..color = const Color(0xFF00E5FF)
                ..style = PaintingStyle.fill,
            );
            canvas.drawCircle(
              mid,
              handleRadius,
              Paint()
                ..color = const Color(0xFF00363A)
                ..strokeWidth = 1.2 / draftingScale
                ..style = PaintingStyle.stroke,
            );

            // Double arrow perpendicular to the knuckle line (along slope direction)
            final slopeDir = roof.slopeDirection;
            final arrowHalfLen = 4.0 / draftingScale;
            final arrowPaint = Paint()
              ..color = const Color(0xFF00363A)
              ..strokeWidth = 1.2 / draftingScale
              ..strokeCap = StrokeCap.round
              ..style = PaintingStyle.stroke;
            canvas.drawLine(
              mid - slopeDir * arrowHalfLen,
              mid + slopeDir * arrowHalfLen,
              arrowPaint,
            );
          }
        }
      }

      // 4. Perimeter edges:
      // "Покривите от долните нива да се показват с тънки линии и с кота.
      //  Покривите от ниво Покривни линии да са с дебели линии"
      for (final contour in ArchitectPathSolid.contours(path)) {
        for (var j = 0; j < contour.length; j++) {
          final a = contour[j];
          final b = contour[(j + 1) % contour.length];
          final i = ArchitectRoofJunctions.originalEdge(roof, a, b);
          final kind = i == null
              ? ArchitectRoofEdgeKind.hipOrValley
              : ArchitectRoofGeometry.classifyEdge(roof, i, storey.roofs);
          final isEaves = i == roof.safeEavesEdgeIndex;
          final endpoints = [
            '${(a.dx * 1e5).round()},${(a.dy * 1e5).round()}',
            '${(b.dx * 1e5).round()},${(b.dy * 1e5).round()}',
          ]..sort();
          if (!drawnEdges.add(endpoints.join(':')) && !isSelected) continue;

          final edgeColor = isSelected
              ? (isEaves ? const Color(0xFF00E676) : const Color(0xFFFFAB40))
              : (isLowerLevel
                    ? baseColor.withValues(alpha: 0.65)
                    : baseColor.withValues(alpha: isGhost ? 0.30 : 0.88));
          final strokeW = isLowerLevel
              ? (1.0 / scale) // Тънка линия за покриви от долните нива!
              : switch (kind) {
                  ArchitectRoofEdgeKind.ridge ||
                  ArchitectRoofEdgeKind.hipOrValley => 2.4 / scale,
                  ArchitectRoofEdgeKind.eaves =>
                    (isSelected ? 2.8 : 2.0) / scale,
                  ArchitectRoofEdgeKind.verge => 1.6 / scale,
                };

          canvas.drawLine(
            a,
            b,
            Paint()
              ..color = edgeColor
              ..strokeWidth = strokeW
              ..strokeCap = StrokeCap.round,
          );
        }
      }

      // 4b. Parapet (борд) inner boundary, insulation interface & coping cap
      if (roof.parapet.enabled && !isGhost && roof.points.length >= 3) {
        final p = roof.parapet;
        final innerOutline = BimContourDraftingGeometry.offsetPolygon(
          roof.points,
          -p.totalThickness,
        );
        if (innerOutline.length >= 3) {
          final innerPaint = Paint()
            ..color = baseColor.withValues(alpha: isLowerLevel ? 0.5 : 0.85)
            ..strokeWidth = 1.4 / scale
            ..style = PaintingStyle.stroke;
          canvas.drawPath(Path()..addPolygon(innerOutline, true), innerPaint);
        }

        if (p.exteriorInsulationThickness > 0.01) {
          final insulOutline = BimContourDraftingGeometry.offsetPolygon(
            roof.points,
            -p.exteriorInsulationThickness,
          );
          if (insulOutline.length >= 3) {
            final insulPaint = Paint()
              ..color = baseColor.withValues(alpha: 0.45)
              ..strokeWidth = 0.8 / scale
              ..style = PaintingStyle.stroke;
            canvas.drawPath(Path()..addPolygon(insulOutline, true), insulPaint);
          }
        }

        if (p.hasCoping && p.copingProjection > 0.01) {
          final copingOutline = BimContourDraftingGeometry.offsetPolygon(
            roof.points,
            p.copingProjection,
          );
          if (copingOutline.length >= 3) {
            final copingPaint = Paint()
              ..color = baseColor.withValues(alpha: 0.40)
              ..strokeWidth = 0.9 / scale
              ..style = PaintingStyle.stroke;
            for (var k = 0; k < copingOutline.length; k++) {
              final ca = copingOutline[k];
              final cb = copingOutline[(k + 1) % copingOutline.length];
              _drawDashedLine(canvas, ca, cb, copingPaint, dashLength: 0.15, gapLength: 0.10);
            }
          }
        }
      }

      // 5. Slope arrow and elevation/angle badge at centroid
      if (!isGhost && (ArchitectTextScope.current != null || scale > 8.0)) {
        _drawSlopeIndicator(
          canvas: canvas,
          storey: storey,
          roof: roof,
          scale: scale,
          color: isSelected ? const Color(0xFFFFCC80) : baseColor,
          isSelected: isSelected,
          isLowerLevel: isLowerLevel,
          showElevation: !storey.isRoof && project?.activeStorey.isRoof != true,
          position: junctions.labelPoint(roof),
          availableArea: path,
          avoid: [
            if (project != null)
              for (final p in ArchitectServiceGeometry.penetrations(
                project,
                storey,
                roof,
              ))
                p.opening.getBounds().inflate(.10),
          ],
        );
      }

      for (final arrow in roof.slopeArrows) {
        final arrowSelected =
            !isGhost && !isLowerLevel && selectedIds.contains(arrow.id);
        drawPlacedSlopeArrow(
          canvas: canvas,
          roof: roof,
          arrow: arrow,
          scale: scale,
          color: arrowSelected
              ? const Color(0xFF00E5FF)
              : isSelected
              ? const Color(0xFFFFCC80)
              : Color(arrow.colorValue),
          isSelected: arrowSelected,
        );
      }
    }
  }

  static ({Offset start, Offset end, Offset slopeDir}) _arrowSegmentAt(
    Offset position,
    Offset slopeDir,
    double arrowLength,
    double scale,
  ) {
    final safeScale = scale > 1e-6 ? scale : 100.0;
    final halfLen = math.max(arrowLength * 0.5, 18.0 / safeScale);
    return (
      start: position - slopeDir * halfLen,
      end: position + slopeDir * halfLen,
      slopeDir: slopeDir,
    );
  }

  static Path _arrowOutlineAt(
    Offset position,
    Offset slopeDir,
    ArchitectRoofSlopeArrow arrow,
    double scale,
  ) {
    final safeScale = scale > 1e-6 ? scale : 100.0;
    final seg = _arrowSegmentAt(position, slopeDir, arrow.arrowLength, safeScale);
    final perp = Offset(-seg.slopeDir.dy, seg.slopeDir.dx);
    final halfBand = math.max(arrow.fontSize * 1.35, 18.0 / safeScale);
    return Path()..addPolygon([
      seg.start - perp * halfBand,
      seg.end - perp * halfBand,
      seg.end + perp * halfBand,
      seg.start + perp * halfBand,
    ], true);
  }

  static bool _hitTestArrowAt(
    Offset position,
    Offset slopeDir,
    ArchitectRoofSlopeArrow arrow,
    Offset point,
    double tolerance,
    double scale,
  ) {
    final safeScale = scale > 1e-6 ? scale : 100.0;
    final seg = _arrowSegmentAt(position, slopeDir, arrow.arrowLength, safeScale);
    final perp = Offset(-seg.slopeDir.dy, seg.slopeDir.dx);
    final rel = point - position;
    final along = rel.dx * seg.slopeDir.dx + rel.dy * seg.slopeDir.dy;
    final cross = (rel.dx * perp.dx + rel.dy * perp.dy).abs();
    final halfLen = (seg.end - position).distance;
    final bandHalf = math.max(arrow.fontSize * 1.15, 14.0 / safeScale);
    return along.abs() <= halfLen + tolerance && cross <= bandHalf + tolerance;
  }

  static ({Offset slopeDir, double percent, double degrees}) _pathwaySlopeData(
    ArchitectPathway pathway,
    ArchitectRoofSlopeArrow arrow, {
    ArchitectProject? project,
    ArchitectTerrainSampler? terrainSampler,
  }) {
    final sampler =
        terrainSampler ??
        (project == null
            ? null
            : ArchitectTerrainComposite.createSampler(
                project,
                respectLayerVisibility: true,
              ));
    final info = ArchitectPathwayGeometry.slopeAtPoint(
      pathway,
      arrow.position,
      groundZAt: (p) => sampler?.evaluateAt(p) ?? 0.0,
      tryGroundZAt: sampler?.evaluateAt,
    );
    final slopeDir = arrow.direction == RoofSlopeDirection.upslope
        ? -info.downslopeDirection
        : info.downslopeDirection;
    return (
      slopeDir: slopeDir,
      percent: info.percent,
      degrees: info.degrees,
    );
  }

  /// Resolves the start point, tip point, and normalized direction of a slope arrow.
  static ({Offset start, Offset end, Offset slopeDir}) slopeArrowSegment(
    ArchitectRoofPlane roof,
    ArchitectRoofSlopeArrow arrow, {
    double scale = 100,
  }) {
    final slopeDir = arrow.direction == RoofSlopeDirection.upslope
        ? roof.slopeDirection
        : roof.drainageDirection;
    return _arrowSegmentAt(arrow.position, slopeDir, arrow.arrowLength, scale);
  }

  /// Computes a selection/highlight envelope around the slope arrow and its parallel labels.
  static Path slopeArrowOutline(
    ArchitectRoofPlane roof,
    ArchitectRoofSlopeArrow arrow, {
    double scale = 100,
  }) {
    final slopeDir = arrow.direction == RoofSlopeDirection.upslope
        ? roof.slopeDirection
        : roof.drainageDirection;
    return _arrowOutlineAt(arrow.position, slopeDir, arrow, scale);
  }

  /// Bounding box covering a slope arrow and its top/bottom labels.
  static Rect slopeArrowBounds(
    ArchitectRoofPlane roof,
    ArchitectRoofSlopeArrow arrow, {
    double scale = 100,
  }) => slopeArrowOutline(roof, arrow, scale: scale).getBounds();

  /// Returns true when [point] hits the slope arrow shaft or parallel label band.
  static bool hitTestSlopeArrow(
    ArchitectRoofPlane roof,
    ArchitectRoofSlopeArrow arrow,
    Offset point, {
    required double tolerance,
    double scale = 100,
  }) {
    final slopeDir = arrow.direction == RoofSlopeDirection.upslope
        ? roof.slopeDirection
        : roof.drainageDirection;
    return _hitTestArrowAt(
      arrow.position,
      slopeDir,
      arrow,
      point,
      tolerance,
      scale,
    );
  }

  /// Computes a selection/highlight envelope around a pathway slope arrow.
  static Path pathwaySlopeArrowOutline(
    ArchitectPathway pathway,
    ArchitectRoofSlopeArrow arrow, {
    ArchitectProject? project,
    double scale = 100,
  }) {
    final data = _pathwaySlopeData(pathway, arrow, project: project);
    return _arrowOutlineAt(arrow.position, data.slopeDir, arrow, scale);
  }

  /// Bounding box covering a pathway slope arrow and its top/bottom labels.
  static Rect pathwaySlopeArrowBounds(
    ArchitectPathway pathway,
    ArchitectRoofSlopeArrow arrow, {
    ArchitectProject? project,
    double scale = 100,
  }) => pathwaySlopeArrowOutline(pathway, arrow, project: project, scale: scale).getBounds();

  /// Returns true when [point] hits a pathway slope arrow shaft or parallel label band.
  static bool hitTestPathwaySlopeArrow(
    ArchitectPathway pathway,
    ArchitectRoofSlopeArrow arrow,
    Offset point, {
    required double tolerance,
    ArchitectProject? project,
    double scale = 100,
  }) {
    final data = _pathwaySlopeData(pathway, arrow, project: project);
    return _hitTestArrowAt(
      arrow.position,
      data.slopeDir,
      arrow,
      point,
      tolerance,
      scale,
    );
  }

  static String _formatPathwayPercent(double pct) {
    if (pct < 0.05) return '0%';
    if (pct < 10 && (pct - pct.round()).abs() > 0.05) {
      return '${pct.toStringAsFixed(1)}%';
    }
    return '${pct.round()}%';
  }

  static String _formatPathwayDegree(double deg) {
    if (deg < 0.05) return '0°';
    return '${deg.toStringAsFixed(deg % 1 == 0 ? 0 : 1)}°';
  }

  static void drawPathwaySlopeArrow({
    required Canvas canvas,
    required ArchitectPathway pathway,
    required ArchitectRoofSlopeArrow arrow,
    ArchitectProject? project,
    ArchitectTerrainSampler? terrainSampler,
    required double scale,
    required Color color,
    bool isSelected = false,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
  }) {
    final data = _pathwaySlopeData(
      pathway,
      arrow,
      project: project,
      terrainSampler: terrainSampler,
    );
    _drawSlopeArrowVector(
      canvas: canvas,
      position: arrow.position,
      slopeDir: data.slopeDir,
      pctLabel: _formatPathwayPercent(data.percent),
      degLabel: _formatPathwayDegree(data.degrees),
      arrow: arrow,
      scale: scale,
      color: color,
      isSelected: isSelected,
      palette: palette,
    );
  }

  static void drawPlacedSlopeArrow({
    required Canvas canvas,
    required ArchitectRoofPlane roof,
    required ArchitectRoofSlopeArrow arrow,
    required double scale,
    required Color color,
    bool isSelected = false,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
  }) {
    final slopeDir = arrow.direction == RoofSlopeDirection.upslope
        ? roof.slopeDirection
        : roof.drainageDirection;
    _drawSlopeArrowVector(
      canvas: canvas,
      position: arrow.position,
      slopeDir: slopeDir,
      pctLabel: roof.formatSlope(RoofSlopeFormat.percent),
      degLabel: roof.formatSlope(RoofSlopeFormat.degree),
      arrow: arrow,
      scale: scale,
      color: color,
      isSelected: isSelected,
      palette: palette,
    );
  }

  static void _drawSlopeArrowVector({
    required Canvas canvas,
    required Offset position,
    required Offset slopeDir,
    required String pctLabel,
    required String degLabel,
    required ArchitectRoofSlopeArrow arrow,
    required double scale,
    required Color color,
    bool isSelected = false,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
  }) {
    final safeScale = scale > 1e-6 ? scale : 100.0;
    final scope = ArchitectTextScope.current;
    final baseFont = scope != null
        ? scope.fontSize(arrow.id, ArchitectAnnotationRole.ordinary) *
              (arrow.fontSize / 0.22)
        : arrow.fontSize;
    final fontSize = math.max(baseFont, 9.0 / safeScale);

    final labelColor = isSelected
        ? color
        : palette.foreground(Color(arrow.colorValue));

    ArchitectTextPainter makePainter(String text) => ArchitectTextPainter(
      role: ArchitectAnnotationRole.ordinary,
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: labelColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final topTp = makePainter(pctLabel);
    final bottomTp = makePainter(degLabel);

    final seg = _arrowSegmentAt(position, slopeDir, arrow.arrowLength, safeScale);
    final totalLen = (seg.end - seg.start).distance;
    final perp = Offset(-seg.slopeDir.dy, seg.slopeDir.dx);

    // Crisp architectural barbed arrowhead + tail tick
    final headLen = math.max(
      totalLen * 0.22,
      12.0 / safeScale,
    ).clamp(8.0 / safeScale, totalLen * 0.45);
    final wingHalf = headLen * 0.42;
    final arrowBase = seg.end - seg.slopeDir * (headLen * 0.72);
    final headPath = Path()
      ..moveTo(seg.end.dx, seg.end.dy)
      ..lineTo(
        (seg.end - seg.slopeDir * headLen + perp * wingHalf).dx,
        (seg.end - seg.slopeDir * headLen + perp * wingHalf).dy,
      )
      ..lineTo(arrowBase.dx, arrowBase.dy)
      ..lineTo(
        (seg.end - seg.slopeDir * headLen - perp * wingHalf).dx,
        (seg.end - seg.slopeDir * headLen - perp * wingHalf).dy,
      )
      ..close();

    final arrowPaint = Paint()
      ..color = color
      ..strokeWidth =
          (isSelected ? arrow.strokeWidth + 1.0 : arrow.strokeWidth) /
          safeScale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(seg.start, arrowBase, arrowPaint);
    final tailHalf = headLen * 0.24;
    canvas.drawLine(
      seg.start - perp * tailHalf,
      seg.start + perp * tailHalf,
      arrowPaint,
    );
    canvas.drawPath(
      headPath,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );

    // Both values parallel to the arrow shaft: percent above, degrees below
    var textAngle = math.atan2(seg.slopeDir.dy, seg.slopeDir.dx);
    if (textAngle > math.pi / 2 || textAngle < -math.pi / 2) {
      textAngle += math.pi;
    }
    final labelGap = math.max(fontSize * 0.22, 3.0 / safeScale);
    final padX = math.max(fontSize * 0.18, 2.5 / safeScale);
    final padY = math.max(fontSize * 0.08, 1.5 / safeScale);
    final haloPaint = Paint()
      ..color = palette.background.withValues(alpha: 0.78)
      ..style = PaintingStyle.fill;

    void paintRotatedLabel(ArchitectTextPainter tp, double dy) {
      final offset = Offset(-tp.width * 0.5, dy);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            offset.dx - padX,
            offset.dy - padY,
            tp.width + padX * 2,
            tp.height + padY * 2,
          ),
          Radius.circular(3.0 / safeScale),
        ),
        haloPaint,
      );
      tp.paint(canvas, offset);
    }

    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(textAngle);
    paintRotatedLabel(topTp, -labelGap - topTp.height);
    paintRotatedLabel(bottomTp, labelGap);
    canvas.restore();
  }

  /// Returns true if [worldPoint] hits the interactive knuckle handle of a Mansard roof.
  static bool hitTestKnuckleHandle(
    ArchitectRoofPlane roof,
    Offset worldPoint, {
    required double scale,
  }) {
    if (!roof.isMansard) return false;
    final mid = roof.knuckleMidpoint;
    if (mid == null) return false;
    final radius = math.max(0.40, 18.0 / scale);
    return (worldPoint - mid).distance <= radius;
  }

  /// Returns true if [worldPoint] taps on the central slope direction arrow/badge of [roof].
  static bool hitTestSlopeIndicator(
    ArchitectRoofPlane roof,
    Offset worldPoint, {
    required double scale,
    ArchitectStorey? storey,
    ArchitectProject? project,
  }) {
    if (roof.points.length < 3) return false;
    final radius = math.max(0.45, 22.0 / scale);
    final center =
        _slopeIndicatorCenters[roof] ??
        (storey == null
            ? roof.centroid
            : ArchitectRoofJunctions.of(
                storey,
                project: project,
              ).labelPoint(roof));
    return (worldPoint - center).distance <= radius;
  }

  static void _drawSlopeIndicator({
    required Canvas canvas,
    required ArchitectStorey storey,
    required ArchitectRoofPlane roof,
    required double scale,
    required Color color,
    bool isSelected = false,
    bool isLowerLevel = false,
    required bool showElevation,
    Offset? position,
    Path? availableArea,
    List<Rect> avoid = const [],
  }) {
    final scope = ArchitectTextScope.current;
    if (scope != null) {
      scale = 11 / scope.height(roof.id, ArchitectAnnotationRole.ordinary);
    }
    // The Roof Lines plan uses a slope-only badge for every roof level.
    final degText = roof.slopeDegrees.toStringAsFixed(
      roof.slopeDegrees % 1 == 0 ? 0 : 1,
    );
    final upperDegText = roof.upperSlopeDegrees.toStringAsFixed(
      roof.upperSlopeDegrees % 1 == 0 ? 0 : 1,
    );
    final pctText = roof.slopePercent.round();
    final slopeText = roof.isMansard
        ? '$degText° / $upperDegText°'
        : '$degText° ($pctText%)';
    final ridgeZ = storey.elevation + roof.ridgeTopElevation;
    final sign = ridgeZ >= 0 ? '+' : '';
    final ridgeLabel = scope?.length(ridgeZ) ?? ridgeZ.toStringAsFixed(2);
    final label = !showElevation
        ? slopeText
        : isLowerLevel
        ? '${scope?.length(storey.elevation) ?? storey.elevationLabel}  $degText°'
        : '$slopeText  $sign$ridgeLabel';

    final fontSize = 11.0 / scale;
    final tp = ArchitectTextPainter(
      elementId: roof.id,
      role: ArchitectAnnotationRole.ordinary,
      modelScale: 1,
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: ArchitectPaperStyle.ink,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    var center = position ?? roof.centroid;
    final dir = roof.drainageDirection;
    if (avoid.isNotEmpty && availableArea != null) {
      List<Rect> symbolBounds(Offset point) => [
        Rect.fromLTWH(
          point.dx - tp.width / 2 - 4 / scale,
          point.dy + 4 / scale,
          tp.width + 8 / scale,
          tp.height + 4 / scale,
        ).inflate(2 / scale),
        Rect.fromPoints(
          point - dir * (18 / scale),
          point + dir * (18 / scale),
        ).inflate(6 / scale),
      ];
      bool fits(Offset point) {
        return symbolBounds(point).every(
          (bounds) =>
              [
                bounds.topLeft,
                bounds.topRight,
                bounds.bottomLeft,
                bounds.bottomRight,
                bounds.center,
              ].every(availableArea.contains) &&
              avoid.every((obstacle) => !obstacle.overlaps(bounds)),
        );
      }

      if (!fits(center)) {
        final bounds = availableArea.getBounds();
        final candidates = [
          for (final y in [.5, .4, .6, .25, .75, .1, .9])
            for (final x in [.5, .4, .6, .25, .75, .1, .9])
              Offset(
                bounds.left + bounds.width * x,
                bounds.top + bounds.height * y,
              ),
        ];
        center = candidates.where(fits).firstOrNull ?? center;
      }
    }
    final arrowHalfLen = 18.0 / scale;
    if (scope?.publication != true && canvas is! ArchitectVectorCanvas) {
      _slopeIndicatorCenters[roof] = center;
    }
    final start = center - dir * arrowHalfLen;
    final end = center + dir * arrowHalfLen;

    if (isSelected) {
      final draftingScale = math.max(scale, 80.0);
      final haloRadius = 16.0 / draftingScale;
      canvas.drawCircle(
        center,
        haloRadius,
        Paint()
          ..color = const Color(0x3300E5FF)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        center,
        haloRadius,
        Paint()
          ..color = const Color(0xAA00E5FF)
          ..strokeWidth = 1.2 / draftingScale
          ..style = PaintingStyle.stroke,
      );
    }

    final arrowPaint = Paint()
      ..color = color.withValues(alpha: isLowerLevel ? 0.70 : 0.95)
      ..strokeWidth = (isSelected ? 2.1 : (isLowerLevel ? 1.2 : 1.6)) / scale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(start, end, arrowPaint);

    // The automatic arrow points toward the lower edge.
    final headLen = 6.0 / scale;
    final perp = Offset(-dir.dy, dir.dx);
    final head1 = end - dir * headLen + perp * (headLen * 0.55);
    final head2 = end - dir * headLen - perp * (headLen * 0.55);
    canvas.drawLine(end, head1, arrowPaint);
    canvas.drawLine(end, head2, arrowPaint);

    final padX = 4.0 / scale;
    final padY = 2.0 / scale;
    final labelOffset = center + Offset(-tp.width / 2, 6.0 / scale);
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        labelOffset.dx - padX,
        labelOffset.dy - padY,
        tp.width + padX * 2,
        tp.height + padY * 2,
      ),
      Radius.circular(4.0 / scale),
    );

    if (isLowerLevel) {
      canvas.drawRRect(
        bgRect,
        Paint()
          ..color = const Color(0x8800E5FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8 / scale,
      );
    }
    tp.paint(canvas, labelOffset);
  }

  // === SECTION: [SEC-ROOF-DRAFT] INTERACTIVE ROOF DRAFTING PREVIEW ===
  // --- SUBSECTION: [TAG:ROOF_DRAFT_PREVIEW] Roof polygon and snap guides ---

  static void paintDraftRoof({
    required Canvas canvas,
    required ArchitectRoofTool roofTool,
    required double scale,
    required ArchitectUnit units,
    int? decimals,
  }) {
    if (!roofTool.isDrafting) return;

    // 1. Magnetic snap guides
    if (roofTool.activeMagneticGuides.isNotEmpty) {
      final guidePaint = Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.7)
        ..strokeWidth = 1.0 / scale
        ..style = PaintingStyle.stroke;
      for (final (gA, gB) in roofTool.activeMagneticGuides) {
        _drawDashedLine(
          canvas,
          gA,
          gB,
          guidePaint,
          dashLength: 8.0 / scale,
          gapLength: 5.0 / scale,
        );
      }
    }

    final poly = roofTool.previewPolygon;
    if (poly.isEmpty) return;

    const accent = Color(0xFFFF7043);
    if (poly.length >= 3) {
      final path = Path()..addPolygon(poly, true);
      canvas.drawPath(
        path,
        Paint()
          ..color = accent.withValues(alpha: 0.18)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = accent
          ..strokeWidth = 2.0 / scale
          ..style = PaintingStyle.stroke,
      );
    } else if (poly.length == 2) {
      canvas.drawLine(
        poly[0],
        poly[1],
        Paint()
          ..color = accent
          ..strokeWidth = 2.0 / scale,
      );
    }

    // Draw vertices and live edge lengths
    final draftingScale = math.max(scale, 80.0);
    for (var i = 0; i < poly.length; i++) {
      final a = poly[i];
      if (i == 0) {
        // High-contrast clear start marker (Feature 2)
        canvas.drawCircle(
          a,
          7.5 / draftingScale,
          Paint()
            ..color = const Color(0xFF00E676).withValues(alpha: 0.25)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          a,
          5.5 / draftingScale,
          Paint()
            ..color = const Color(0xDE000000)
            ..strokeWidth = 2.4 / draftingScale
            ..style = PaintingStyle.stroke,
        );
        canvas.drawCircle(
          a,
          4.8 / draftingScale,
          Paint()
            ..color = const Color(0xFF00E676)
            ..strokeWidth = 1.6 / draftingScale
            ..style = PaintingStyle.stroke,
        );
        canvas.drawCircle(
          a,
          2.8 / draftingScale,
          Paint()..color = const Color(0xFF00E676),
        );
        canvas.drawCircle(
          a,
          1.3 / draftingScale,
          Paint()..color = Colors.white,
        );
      } else {
        canvas.drawCircle(
          a,
          4.2 / draftingScale,
          Paint()
            ..color = const Color(0xDE000000)
            ..strokeWidth = 2.0 / draftingScale
            ..style = PaintingStyle.stroke,
        );
        canvas.drawCircle(a, 3.4 / draftingScale, Paint()..color = accent);
        canvas.drawCircle(
          a,
          1.2 / draftingScale,
          Paint()..color = Colors.white,
        );
      }
      if (i + 1 < poly.length || poly.length >= 3) {
        final b = poly[(i + 1) % poly.length];
        final len = (b - a).distance;
        if (len > 0.15) {
          final mid = (a + b) / 2.0;
          final text = units.format(len, decimals: decimals);
          final fontSize = (10.5 / scale).clamp(0.08, 0.28);
          final tp = ArchitectTextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'ArchitectNoto',
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: mid,
                width: tp.width + 6 / scale,
                height: tp.height + 3 / scale,
              ),
              Radius.circular(3 / scale),
            ),
            Paint()..color = const Color(0xCC1E2229),
          );
          tp.paint(canvas, mid - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
  }

  static void _drawDashedLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    if ((p2 - p1).distance < 1e-6) return;
    architectDrawStyledPath(
      canvas,
      Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy),
      paint,
      lineType: 'DASHED',
      dashPattern: [dashLength, gapLength],
    );
  }
}
