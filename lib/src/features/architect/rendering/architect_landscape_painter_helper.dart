import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../models/architect_hatch_pattern.dart';
import '../models/architect_material_layer.dart';
import '../models/architect_project.dart';
import '../services/architect_landscape_tool.dart';
import '../services/architect_overhang_detector.dart';
import '../services/architect_pathway_geometry.dart';
import '../services/architect_spline_geometry.dart';
import '../services/architect_terrain_composite.dart';
import 'architect_canvas_palette.dart';
import 'architect_hatch_geometry.dart';
import 'architect_overhang_painter_helper.dart';
import 'architect_roof_painter_helper.dart';
import 'architect_vector_scene.dart';

// ============================================================================
// MASTER ARCHITECT LANDSCAPE PAINTER HELPER LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_landscape_painter_helper.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-ARCHITEC] [TAG:ARCH_PAINTER_ARCHITEC] Declarations: `ArchitectElevationPlantPaths`
// [SEC-02-STATE]   [TAG:ARCH_PAINTER_STATE] `ArchitectLandscapePainterHelper` state fields (1 fields: `Architect
// [SEC-03-CORE]    [TAG:ARCH_PAINTER_CORE_LOGIC] Core Operations & Helpers: `drawTerrain` (1 methods)
// [SEC-04-PAINT]   [TAG:ARCH_PAINTER_PAINT_RENDER] Canvas Painting & Geometry Rendering: `_drawTerrainSurface`, `drawPa
// [SEC-05-CORE]    [TAG:ARCH_PAINTER_DRAW_STREETS] Core Operations & Helpers: `drawStreets`, `_drawCurbJointTicks`, `_p
// [SEC-06-PAINT]   [TAG:ARCH_PAINTER_DRAW_SINGLE] Canvas Painting & Geometry Rendering: `_drawSingleSiteFence`, `_draw
// [SEC-07-CORE]    [TAG:ARCH_PAINTER_DRAW_PLAN] Core Operations & Helpers: `drawPlanVegetationItem`, `drawVegetation
// [SEC-08-PAINT]   [TAG:ARCH_PAINTER_ELEVATION_PLANT] Canvas Painting & Geometry Rendering: `buildElevationPlantPaths`, `_
// [SEC-09-CORE]    [TAG:ARCH_PAINTER_DRAW_ACTIVE] Core Operations & Helpers: `drawActiveLandscapeDraft`, `drawPickedCo
// [SEC-10-DIMS]    [TAG:ARCH_PAINTER_DIMS_ANNOT] Dimensions, Text & Annotations: `_drawSmallLabel`, `_starburstPath`,
// [SEC-11-PARSE]   [TAG:ARCH_PAINTER_PARSER_IO] Parsing, Serialization & Underlays: `drawBuildingSiteUnderlay`, `_dr
// ============================================================================


// === SECTION: [SEC-01-ARCHITEC] CLASS ArchitectElevationPlantPaths ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_ARCHITEC] Declarations: `ArchitectElevationPlantPaths` ---
/// Vector paths for a single vegetation item projected into 2D Section or Elevation view.
class ArchitectElevationPlantPaths {
  final Path canopyFill;
  final Path canopyOutline;
  final Path trunkAndBranches;

  const ArchitectElevationPlantPaths({
    required this.canopyFill,
    required this.canopyOutline,
    required this.trunkAndBranches,
  });
}

// === SECTION: [SEC-02-STATE] ARCHITECTLANDSCAPEPAINTERHELPER STATE & FIELDS ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_STATE] `ArchitectLandscapePainterHelper` state fields (1 fields: `ArchitectLandscapePainterHelper._`) ---
/// Clean, print-first 2D Plan & 2D Elevation/Section vector graphics for
/// Terrain, Pathways with Automatic Curbs, Site Fences/Gabions, and Vegetation.
class ArchitectLandscapePainterHelper {
  ArchitectLandscapePainterHelper._();

  // ===========================================================================
  // 1. TERRAIN SURFACE IN 2D PLAN (EXISTING & PROPOSED)
  // ===========================================================================

// === SECTION: [SEC-03-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_CORE_LOGIC] Core Operations & Helpers: `drawTerrain` (1 methods) ---
  static void drawTerrain({
    required Canvas canvas,
    required ArchitectProject project,
    required double zoomScale,
    required Set<String> selectedIds,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    AppLocalizations? l10n,
    List<List<Offset>> siteBuilding = const [],
    bool showContourLevels = true,
    bool showSurveyLevels = true,
    bool showProjectLevels = true,
  }) {
    final showExisting =
        project.isLayerVisible(ArchitectLayer.terrainExistingLayerId) &&
        project.existingTerrain.isNotEmpty;
    final showProposed =
        project.isLayerVisible(ArchitectLayer.terrainProposedLayerId) &&
        project.proposedTerrain.isNotEmpty;
    final zones = showProposed
        ? ArchitectTerrainComposite.resolveModificationZones(project)
        : const <ArchitectTerrainModificationZone>[];
    final publication = ArchitectTextScope.current?.publication == true;
    final contourMask = publication && (showExisting || showProposed)
        ? _terrainContourMask(project, siteBuilding)
        : null;
    final contourLabels = publication ? <Rect>[] : null;

    if (showExisting) {
      var clipped = false;
      if (showProposed && zones.isNotEmpty) {
        final exBounds = project.existingTerrain.bounds;
        if (exBounds != null && !exBounds.isEmpty) {
          var zoneUnion = Path();
          for (final z in zones) {
            if (z.outerPolygon.length < 3) continue;
            final zp = _polygonPath(z.outerPolygon, closed: true);
            try {
              zoneUnion = Path.combine(PathOperation.union, zoneUnion, zp);
            } catch (_) {
              zoneUnion.addPath(zp, Offset.zero);
            }
          }
          if (!zoneUnion.getBounds().isEmpty) {
            final clipOuter = Path()..addRect(exBounds.inflate(50.0));
            Path clipOutside;
            try {
              clipOutside = Path.combine(
                PathOperation.difference,
                clipOuter,
                zoneUnion,
              );
            } catch (_) {
              clipOutside = Path()
                ..fillType = PathFillType.evenOdd
                ..addRect(exBounds.inflate(50.0))
                ..addPath(zoneUnion, Offset.zero);
            }
            canvas.save();
            canvas.clipPath(clipOutside);
            clipped = true;
          }
        }
      }

      _drawTerrainSurface(
        canvas: canvas,
        project: project,
        surface: project.existingTerrain,
        zoomScale: zoomScale,
        selectedIds: selectedIds,
        isProposed: false,
        palette: palette,
        l10n: l10n,
        contourMask: contourMask,
        contourLabels: contourLabels,
        showContourLevels: showContourLevels,
        showLevels: showSurveyLevels,
      );

      if (clipped) {
        canvas.restore();
      }
    }

    if (showProposed) {
      architectDrawingSources(canvas, const [], 'terrain');
      _drawTerrainSurface(
        canvas: canvas,
        project: project,
        surface: project.proposedTerrain,
        zoomScale: zoomScale,
        selectedIds: selectedIds,
        isProposed: true,
        palette: palette,
        l10n: l10n,
        contourMask: contourMask,
        contourLabels: contourLabels,
        showContourLevels: showContourLevels,
        showLevels: showProjectLevels,
        padZones: {
          for (final zone in zones)
            if (zone.padElevation != null) zone.sourceBoundaryId: zone,
        },
      );

      // Draw daylight toe/crest rings and batter hachures for sloped boundaries/pads
      final slopePaint = Paint()
        ..color = const Color(0xFF2E6B3E).withValues(alpha: 0.72)
        ..strokeWidth = 1.1 / zoomScale
        ..style = PaintingStyle.stroke;
      final tickPaint = Paint()
        ..color = const Color(0xFF2E6B3E).withValues(alpha: 0.50)
        ..strokeWidth = 0.85 / zoomScale
        ..style = PaintingStyle.stroke;
      final retainingPaint = Paint()
        ..color = palette.foreground(ArchitectPaperStyle.ink)
        ..strokeWidth = ArchitectLineWeights.projection / zoomScale
        ..style = PaintingStyle.stroke;
      architectDrawingSources(canvas, const [], 'terrain');
      for (final coping in ArchitectTerrainComposite.retainingWallCopings(
        zones,
        cutouts: [
          for (final boundary in project.proposedTerrain.boundaries)
            if (boundary.isHole) boundary.polygon,
        ],
      )) {
        canvas.drawPath(coping.footprint, retainingPaint);
      }

      void drawHachures(Offset aIn, Offset bIn, Offset aOut, Offset bOut) {
        final steps = ((bIn - aIn).distance / 1.2).clamp(2, 24).round();
        for (var k = 0; k < steps; k++) {
          final t = (k + 0.5) / steps;
          final pIn = Offset.lerp(aIn, bIn, t)!;
          final pOut = Offset.lerp(aOut, bOut, t)!;
          final pHalf = Offset.lerp(pIn, pOut, k.isEven ? 0.85 : 0.48)!;
          canvas.drawLine(pIn, pHalf, tickPaint);
        }
      }

      for (final z in zones) {
        if (z.transition == ArchitectTerrainEdgeTransition.automatic) {
          for (var i = 0; i < z.innerPolygon.length; i++) {
            final slope = z.automaticSlopes[i];
            if (slope == null) continue;
            _drawDashedPath(
              canvas,
              _polygonPath(
                [for (final sample in slope.samples) sample.toe],
                closed: false,
              ),
              slopePaint,
              dashLength: 0.45,
              gapLength: 0.25,
            );
            for (var j = 1; j < slope.samples.length; j++) {
              final first = slope.samples[j - 1];
              final second = slope.samples[j];
              drawHachures(first.crest, second.crest, first.toe, second.toe);
            }
          }
          continue;
        }
        if (!z.hasDaylightRing) continue;
        _drawDashedPath(
          canvas,
          _polygonPath(z.outerPolygon, closed: true),
          slopePaint,
          dashLength: 0.45,
          gapLength: 0.25,
        );
        final n = math.min(z.innerPolygon.length, z.outerPolygon.length);
        for (var i = 0; i < n; i++) {
          drawHachures(
            z.innerPolygon[i],
            z.innerPolygon[(i + 1) % n],
            z.outerPolygon[i],
            z.outerPolygon[(i + 1) % n],
          );
        }
      }
    }
  }

  /// Follow the same paving and curb outlines used by [drawPathways].
  static Path? _terrainContourMask(
    ArchitectProject project,
    List<List<Offset>> building,
  ) {
    final paving = _visiblePathways(project, project.activeStorey);
    final footprints = Path();
    void addPolygon(List<Offset> points) {
      if (points.length < 3) return;
      footprints.addPolygon(
        BimPolygonGeometry.signedArea(points) >= 0
            ? points
            : points.reversed.toList(),
        true,
      );
    }

    for (final points in building) {
      addPolygon(points);
    }
    for (final path in paving) {
      addPolygon(path.pavingPolygon);
      addPolygon(path.leftCurbPolygon);
      addPolygon(path.rightCurbPolygon);
    }
    // The paths above share winding so their overlaps remain inside the mask.
    // Resolve corner pieces with a union because their winding can vary.
    var mask = footprints;
    for (final corner in ArchitectPathwayNetwork.resolveCorners(paving)) {
      mask = _safePathOp(PathOperation.union, mask, corner.pavingCorner);
      for (final curb in corner.curbCorners) {
        mask = _safePathOp(PathOperation.union, mask, curb.path);
      }
    }
    return mask.getBounds().isEmpty ? null : mask;
  }

  static List<ArchitectPathway> _visiblePathways(
    ArchitectProject project,
    ArchitectStorey storey,
  ) => [
    for (final pathway in storey.pathways)
      if (pathway.points.length >= 2 &&
          project.isElementVisible(pathway.id, ArchitectLayer.pathwayLayerId))
        pathway,
  ];

  // === SECTION: [SEC-04-PAINT] CANVAS PAINTING & GEOMETRY RENDERING ===
  // --- SUBSECTION: [TAG:ARCH_PAINTER_PAINT_RENDER] Canvas Painting & Geometry Rendering: `_drawTerrainSurface`, `drawPathways`, `_drawBoundaryGrassTicks` (3 methods) ---
  static void _drawTerrainSurface({
    required Canvas canvas,
    required ArchitectProject project,
    required ArchitectTerrainSurface surface,
    required double zoomScale,
    required Set<String> selectedIds,
    required bool isProposed,
    required ArchitectCanvasPalette palette,
    required AppLocalizations? l10n,
    required Path? contourMask,
    required List<Rect>? contourLabels,
    required bool showContourLevels,
    required bool showLevels,
    Map<String, ArchitectTerrainModificationZone> padZones = const {},
  }) {
    final highlightedIds = surface.expandMemberIds(selectedIds);
    final paper = ArchitectTextScope.current;
    final publication = paper?.publication == true;
    final levelRole = isProposed
        ? ArchitectAnnotationRole.projectLevel
        : ArchitectAnnotationRole.site;
    final primaryColor = isProposed
        ? const Color(0xFF2E6B3E)
        : const Color(0xFF7A5C3E);
    final fillTint = isProposed
        ? const Color(0x0D2E6B3E)
        : const Color(0x087A5C3E);

    // 1. Boundaries / Building Pads
    for (final boundary in surface.boundaries) {
      if (boundary.polygon.length < 3) continue;
      architectDrawingSources(canvas, {boundary.id}, 'terrain');
      final isSelected = highlightedIds.contains(boundary.id);
      final path = _polygonPath(boundary.polygon, closed: true);

      canvas.drawPath(
        path,
        Paint()
          ..color = isSelected
              ? const Color(0x222563EB)
              : (boundary.isHole
                  ? const Color(0x12D97706)
                  : (boundary.isCutoutPad ? const Color(0x14D97706) : fillTint))
          ..style = PaintingStyle.fill,
      );

      final borderPaint = Paint()
        ..color = isSelected
            ? const Color(0xFF2563EB)
            : (boundary.isHole
                ? const Color(0xFFD97706)
                : (boundary.isCutoutPad ? const Color(0xFFB45309) : primaryColor))
        ..strokeWidth = (isSelected ? 2.2 : (isProposed ? 1.6 : 1.2)) / zoomScale
        ..style = PaintingStyle.stroke;

      if (isProposed && !boundary.isCutoutPad && !boundary.isHole) {
        canvas.drawPath(path, borderPaint);
        _drawBoundaryGrassTicks(
          canvas,
          boundary.polygon,
          zoomScale,
          borderPaint.color.withValues(alpha: 0.65),
        );
      } else {
        final zone = padZones[boundary.id];
        final outline = zone == null ? path : Path();
        if (zone != null) {
          for (var i = 0; i < boundary.polygon.length; i++) {
            if (zone.isRetainingPadEdge(i)) continue;
            final a = boundary.polygon[i];
            final b = boundary.polygon[(i + 1) % boundary.polygon.length];
            outline
              ..moveTo(a.dx, a.dy)
              ..lineTo(b.dx, b.dy);
          }
        }
        _drawDashedPath(
          canvas,
          outline,
          borderPaint,
          dashLength: boundary.isHole ? 0.60 : 0.45,
          gapLength: boundary.isHole ? 0.25 : 0.22,
        );
      }

      if (!showLevels) continue;
      final bndLabelZ = surface.datumElevation.abs() > 1e-4
          ? (boundary.elevation + surface.datumElevation).toStringAsFixed(2)
          : project.formatLevel(boundary.elevation);
      _drawSmallLabel(
        canvas: canvas,
        text:
            (boundary.isHole
                ? l10n?.architectSiteHoleLevel(bndLabelZ)
                : isProposed
                ? l10n?.architectSiteProposedLevel(bndLabelZ)
                : l10n?.architectSiteExistingLevel(bndLabelZ)) ??
            bndLabelZ,
        worldPos: boundary.polygon.first + const Offset(0.18, -0.18),
        zoomScale: zoomScale,
        color: borderPaint.color,
        elementId: boundary.id,
        role: levelRole,
      );
    }

    // 2. Contour Iso-lines
    final elevUnit = terrainElevationUnit(project.units, project.levelUnits);
    final isScreenCanvas = paper == null;
    final screenClip = isScreenCanvas ? _screenClipBounds(canvas) : null;
    final labelPaths = <(ArchitectTerrainContour, Path, Color)>[];
    final bounds = contourMask == null ? null : surface.bounds;
    final clipContours =
        contourMask != null &&
        bounds != null &&
        bounds.inflate(50).overlaps(contourMask.getBounds());
    if (clipContours) {
      canvas.save();
      canvas.clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(bounds.inflate(50)),
          contourMask,
        ),
      );
    }
    for (final contour in surface.contours) {
      if (contour.points.length < 2) continue;
      if (screenClip != null &&
          !_pointsBounds(contour.points).inflate(0.5).overlaps(screenClip)) {
        continue;
      }
      final isSelected = highlightedIds.contains(contour.id);
      final isSpline = contour.isSpline && contour.points.length >= 3;
      final path = isSpline
          ? ArchitectSplineGeometry.generatePath(
              contour.points,
              closed: contour.closed,
            )
          : _polygonPath(contour.points, closed: contour.closed);
      final contourColor = isSelected
          ? const Color(0xFF2563EB)
          : publication
          ? (isProposed ? const Color(0xFF667767) : const Color(0xFF857462))
          : (isProposed ? const Color(0xFF15803D) : const Color(0xFFB45309));
      final baseWidthPx = isSelected
          ? 3.2
          : contour.isMajor
          ? (isProposed ? 2.8 : 2.5)
          : (isProposed ? 1.9 : 1.7);
      final strokeWidth = publication
          ? (contour.isMajor ? .2 : .12) * paper!.denominator / 1000
          : baseWidthPx / zoomScale;
      architectDrawingSources(canvas, {contour.id}, 'terrainContour');

      if (isScreenCanvas) {
        final haloPaint = Paint()
          ..color = palette.background.withValues(alpha: 0.80)
          ..strokeWidth = (baseWidthPx + 2.4) / zoomScale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;
        canvas.drawPath(path, haloPaint);
      }

      final strokePaint = Paint()
        ..color = contourColor
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (isProposed) {
        canvas.drawPath(path, strokePaint);
      } else {
        _drawDashedPath(
          canvas,
          path,
          strokePaint,
          dashLength: contour.isMajor ? 0.55 : 0.38,
          gapLength: contour.isMajor ? 0.20 : 0.16,
        );
      }

      if (showContourLevels) labelPaths.add((contour, path, contourColor));
    }
    if (clipContours) canvas.restore();
    architectDrawingSources(canvas, const [], 'terrain');

    for (final (contour, path, contourColor) in labelPaths) {
      final cntLabelZ = surface.datumElevation.abs() > 1e-4
          ? elevUnit
              .toUnit(contour.effectiveAbsolute(surface.datumElevation))
              .toStringAsFixed(2)
          : project.formatLevel(contour.elevation);
      final labelText = contour.isMajor && !publication
          ? l10n?.architectSiteMajorContourLevel(cntLabelZ) ?? cntLabelZ
          : cntLabelZ;
      final metric = path.computeMetrics().firstOrNull;
      if (metric == null || metric.length <= 0) continue;
      final totalLen = metric.length;
      final labelCount = totalLen > 45.0 ? 3 : (totalLen > 22.0 ? 2 : 1);
      for (var k = 1; k <= labelCount; k++) {
        final frac = k / (labelCount + 1);
        final offsets = publication
            ? const [0.0, -.12, .12, -.24, .24, -.36, .36]
            : const [0.0];
        for (final delta in offsets) {
          final position = frac + delta;
          if (position <= 0 || position >= 1) continue;
          final anchor = metric.getTangentForOffset(totalLen * position)!;
          if (screenClip != null &&
              !screenClip.inflate(2.0).contains(anchor.position)) {
            continue;
          }
          if (contourMask?.contains(anchor.position) == true) continue;
          final placed = _drawSmallLabel(
            canvas: canvas,
            text: labelText,
            worldPos: anchor.position,
            zoomScale: zoomScale,
            color: contourColor,
            elementId: contour.id,
            role: ArchitectAnnotationRole.contourLevel,
            badge: true,
            badgeBackground: palette.background.withValues(alpha: 0.90),
            contourMask: contourMask,
            contourLabels: contourLabels,
          );
          if (placed) break;
        }
      }
    }

    // 3. Spot Elevations
    final crossRadius = (4.5 / zoomScale).clamp(0.08, 0.28);
    for (final spot in surface.spots) {
      final p = spot.position;
      if (screenClip != null && !screenClip.inflate(1.5).contains(p)) continue;
      architectDrawingSources(canvas, {spot.id}, 'terrain');
      final isSelected = highlightedIds.contains(spot.id);
      final color = isSelected ? const Color(0xFF2563EB) : primaryColor;
      final spotPaint = Paint()
        ..color = color
        ..strokeWidth = (isSelected ? 1.8 : 1.2) / zoomScale
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(p.dx - crossRadius, p.dy),
        Offset(p.dx + crossRadius, p.dy),
        spotPaint,
      );
      canvas.drawLine(
        Offset(p.dx, p.dy - crossRadius),
        Offset(p.dx, p.dy + crossRadius),
        spotPaint,
      );
      if (isProposed) {
        canvas.drawCircle(p, crossRadius * 0.72, spotPaint);
      }

      if (!showLevels) continue;
      final spotLabelZ = surface.datumElevation.abs() > 1e-4
          ? elevUnit
              .toUnit(spot.effectiveAbsolute(surface.datumElevation))
              .toStringAsFixed(2)
          : project.formatLevel(spot.elevation);
      _drawSmallLabel(
        canvas: canvas,
        text: spotLabelZ,
        worldPos: p + Offset(crossRadius * 1.2, -crossRadius * 0.9),
        zoomScale: zoomScale,
        color: color,
        elementId: spot.id,
        role: levelRole,
      );
    }
  }

  static void _drawBoundaryGrassTicks(
    Canvas canvas,
    List<Offset> polygon,
    double zoomScale,
    Color color,
  ) {
    final tickPaint = Paint()
      ..color = color
      ..strokeWidth = 0.9 / zoomScale
      ..style = PaintingStyle.stroke;
    const step = 1.6;
    const tickLen = 0.18;
    for (int i = 0; i < polygon.length; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % polygon.length];
      final d = b - a;
      final len = d.distance;
      if (len < 0.4) continue;
      final u = d / len;
      final n = Offset(-u.dy, u.dx);
      for (double s = step * 0.5; s < len - 0.2; s += step) {
        final base = a + u * s;
        canvas.drawLine(base, base + n * tickLen + u * (tickLen * 0.35), tickPaint);
        canvas.drawLine(
          base + u * 0.10,
          base + u * 0.10 + n * (tickLen * 0.75) - u * (tickLen * 0.25),
          tickPaint,
        );
      }
    }
  }

  // ===========================================================================
  // 2. PATHWAYS WITH AUTOMATIC CURBS IN 2D PLAN
  // ===========================================================================

  static void drawPathways({
    required Canvas canvas,
    required ArchitectProject project,
    required ArchitectStorey storey,
    required double zoomScale,
    required Set<String> selectedIds,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
  }) {
    final visiblePathways = _visiblePathways(project, storey);
    if (visiblePathways.isEmpty) return;

    // Build boolean union of all paving interiors + mitered corners so intersecting
    // pathways merge cleanly without gaps or curb lines cutting across bends.
    final corners = ArchitectPathwayNetwork.resolveCorners(visiblePathways);
    Path mergedPaving = Path();
    final pathwayPolys = <String, Path>{};
    for (final pathway in visiblePathways) {
      final poly = pathway.pavingPolygon;
      if (poly.length < 3) continue;
      final path = _polygonPath(poly, closed: true);
      pathwayPolys[pathway.id] = path;
      mergedPaving = _safePathOp(PathOperation.union, mergedPaving, path);
    }
    for (final corner in corners) {
      mergedPaving = _safePathOp(
        PathOperation.union,
        mergedPaving,
        corner.pavingCorner,
      );
      final hostPath = pathwayPolys[corner.a.id];
      if (hostPath != null) {
        pathwayPolys[corner.a.id] = _safePathOp(
          PathOperation.union,
          hostPath,
          corner.pavingCorner,
        );
      }
    }

    // 1. Draw Paving Fill & Material Hatch
    final hatchVisible = _screenClipBounds(canvas);
    final unitsPerMm = project.dimensionScale.paperToModel(1.0);
    for (final pathway in visiblePathways) {
      final polyPath = pathwayPolys[pathway.id];
      if (polyPath == null) continue;
      architectDrawingSources(canvas, {pathway.id}, 'sitePathway');
      final isSelected = selectedIds.contains(pathway.id);

      canvas.drawPath(
        polyPath,
        Paint()
          ..color = isSelected
              ? const Color(0x242563EB)
              : _pavingFillTint(pathway.material)
          ..style = PaintingStyle.fill,
      );

      final hatchPattern = _pavingHatchPattern(pathway.material);
      if (hatchPattern != null && unitsPerMm > 0) {
        architectDrawingSources(canvas, {pathway.id}, 'sitePathwayHatch');
        final hatchPath = ArchitectHatchGeometry.path(
          boundary: polyPath,
          pattern: hatchPattern,
          unitsPerMm: unitsPerMm,
          scale: pathway.material == ArchitectPavingMaterial.stoneSlabs
              ? 1.8
              : 1.1,
          visibleBounds: hatchVisible,
        );
        canvas.save();
        canvas.clipPath(polyPath);
        canvas.drawPath(
          hatchPath,
          Paint()
            ..color = const Color(0xFF475569).withValues(alpha: 0.42)
            ..strokeWidth = 0.75 / zoomScale
            ..style = PaintingStyle.stroke,
        );
        canvas.restore();
        architectDrawingSources(canvas, {pathway.id}, 'sitePathway');
      }
    }

    // 2. Draw Automatic Left/Right Curbs merged with mitered corner blocks
    architectDrawingSources(
      canvas,
      visiblePathways.map((p) => p.id),
      'sitePathway',
    );
    Path mergedCurbs = Path();
    Path selectedCurbs = Path();
    for (final pathway in visiblePathways) {
      final isSelected = selectedIds.contains(pathway.id);
      for (final curbPoly in [
        pathway.leftCurbPolygon,
        pathway.rightCurbPolygon,
      ]) {
        if (curbPoly.length < 3) continue;
        final rawCurb = _polygonPath(curbPoly, closed: true);
        mergedCurbs = _safePathOp(PathOperation.union, mergedCurbs, rawCurb);
        if (isSelected) {
          selectedCurbs = _safePathOp(PathOperation.union, selectedCurbs, rawCurb);
        }
      }
    }
    for (final corner in corners) {
      final selCorner =
          selectedIds.contains(corner.a.id) || selectedIds.contains(corner.b.id);
      for (final cc in corner.curbCorners) {
        mergedCurbs = _safePathOp(PathOperation.union, mergedCurbs, cc.path);
        if (selCorner) {
          selectedCurbs = _safePathOp(
            PathOperation.union,
            selectedCurbs,
            cc.path,
          );
        }
      }
    }

    final clippedCurbs = _safePathOp(
      PathOperation.difference,
      mergedCurbs,
      mergedPaving,
    );
    if (!clippedCurbs.getBounds().isEmpty) {
      canvas.drawPath(
        clippedCurbs,
        Paint()
          ..color = const Color(0xFFD6D3D1).withValues(alpha: 0.65)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        clippedCurbs,
        Paint()
          ..color = const Color(0xFF334155)
          ..strokeWidth = 1.15 / zoomScale
          ..style = PaintingStyle.stroke,
      );

      // Draw perpendicular curb stone joints every 1.0 m clipped to seamless curbs
      canvas.save();
      canvas.clipPath(clippedCurbs);
      for (final pathway in visiblePathways) {
        for (final curbPoly in [
          pathway.leftCurbPolygon,
          pathway.rightCurbPolygon,
        ]) {
          final halfLen = curbPoly.length ~/ 2;
          if (halfLen >= 2) {
            _drawCurbJointTicks(
              canvas: canvas,
              innerEdge: curbPoly.sublist(0, halfLen),
              outerEdge: curbPoly.sublist(halfLen).reversed.toList(),
              zoomScale: zoomScale,
              color: const Color(0xFF334155).withValues(alpha: 0.65),
            );
          }
        }
      }
      canvas.restore();
    }

    if (!selectedCurbs.getBounds().isEmpty) {
      final clippedSelectedCurbs = _safePathOp(
        PathOperation.difference,
        selectedCurbs,
        mergedPaving,
      );
      canvas.drawPath(
        clippedSelectedCurbs,
        Paint()
          ..color = const Color(0x382563EB)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        clippedSelectedCurbs,
        Paint()
          ..color = const Color(0xFF2563EB)
          ..strokeWidth = 1.8 / zoomScale
          ..style = PaintingStyle.stroke,
      );
    }

    // 3. Draw Merged Paving Seam Outline
    canvas.drawPath(
      mergedPaving,
      Paint()
        ..color = const Color(0xFF334155)
        ..strokeWidth = 1.1 / zoomScale
        ..style = PaintingStyle.stroke,
    );

    // 4. Draw Pathway Stair Groups (treads & uphill arrow), Slope Arrows, and Selected Leading Lines
    final needsTerrain = visiblePathways.any(
      (p) => p.stairGroups.isNotEmpty || p.slopeArrows.isNotEmpty,
    );
    final terrainSampler = needsTerrain
        ? ArchitectTerrainComposite.createSampler(
            project,
            respectLayerVisibility: true,
          )
        : null;
    for (final pathway in visiblePathways) {
      final isSelected = selectedIds.contains(pathway.id);
      if (pathway.stairGroups.isNotEmpty && !pathway.closed) {
        final polyPath = pathwayPolys[pathway.id];
        if (polyPath != null) {
          _drawPathwayStairGroups(
            canvas: canvas,
            pathway: ArchitectPathwayNetwork.withStairLandings(pathway, corners),
            pavingPath: polyPath,
            zoomScale: zoomScale,
            isSelected: isSelected,
            terrainSampler: terrainSampler,
          );
        }
      }
      if (isSelected && pathway.isSegment) {
        final refPaint = Paint()
          ..color = const Color(0xFF00E5FF)
          ..strokeWidth = 2.0 / zoomScale
          ..style = PaintingStyle.stroke;
        if (pathway.isCurved) {
          canvas.drawPath(pathway.arc!.toPath(), refPaint);
        } else {
          _drawDashedPath(
            canvas,
            Path()
              ..moveTo(pathway.startPoint.dx, pathway.startPoint.dy)
              ..lineTo(pathway.endPoint.dx, pathway.endPoint.dy),
            refPaint,
            dashLength: 0.28,
            gapLength: 0.14,
          );
        }
      }
      for (final arrow in pathway.slopeArrows) {
        architectDrawingSources(canvas, {arrow.id}, 'sitePathway');
        final arrowSelected = selectedIds.contains(arrow.id);
        ArchitectRoofPainterHelper.drawPathwaySlopeArrow(
          canvas: canvas,
          pathway: pathway,
          arrow: arrow,
          project: project,
          terrainSampler: terrainSampler,
          scale: zoomScale,
          color: arrowSelected
              ? const Color(0xFF00E5FF)
              : isSelected
              ? const Color(0xFF2563EB)
              : palette.foreground(Color(arrow.colorValue)),
          isSelected: arrowSelected,
          palette: palette,
        );
      }
    }
  }

  static void _drawPathwayStairGroups({
    required Canvas canvas,
    required ArchitectPathway pathway,
    required Path pavingPath,
    required double zoomScale,
    required bool isSelected,
    required ArchitectTerrainSampler? terrainSampler,
  }) {
    final profile = ArchitectPathwayGeometry.resolveProfile(
      pathway,
      groundZAt: (p) => terrainSampler?.evaluateAt(p) ?? 0.0,
      tryGroundZAt: terrainSampler?.evaluateAt,
      stepMeters: 0.50,
    );
    if (profile.flights.isEmpty) return;

    final treadPaint = Paint()
      ..color = isSelected ? const Color(0xFF1D4ED8) : const Color(0xFF1E293B)
      ..strokeWidth = 1.15 / zoomScale
      ..style = PaintingStyle.stroke;
    final fillPaint = Paint()
      ..color = isSelected
          ? const Color(0x1E2563EB)
          : const Color(0x140F172A)
      ..style = PaintingStyle.fill;
    final arrowPaint = Paint()
      ..color = isSelected ? const Color(0xFF0284C7) : const Color(0xFF334155)
      ..strokeWidth = 1.35 / zoomScale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final halfW = pathway.width * 0.5;
    final len = math.max(1e-4, profile.totalLength);

    canvas.save();
    canvas.clipPath(pavingPath);
    for (final flight in profile.flights) {
      if (flight.steps.isEmpty) continue;
      final first = flight.steps.first;
      final last = flight.steps.last;
      final flightPoly = Path()
        ..addPolygon([
          first.p0Center + first.normal0 * halfW,
          last.p1Center + last.normal1 * halfW,
          last.p1Center - last.normal1 * halfW,
          first.p0Center - first.normal0 * halfW,
        ], true);
      canvas.drawPath(flightPoly, fillPaint);

      // Step nosing lines
      for (var i = 0; i <= flight.steps.length; i++) {
        final sEdge = i < flight.steps.length
            ? flight.steps[i].s0
            : flight.steps.last.s1;
        final sample = ArchitectPathwayGeometry.sampleAtRatio(
          pathway,
          (sEdge / len).clamp(0.0, 1.0),
        );
        canvas.drawLine(
          sample.center + sample.normal * halfW,
          sample.center - sample.normal * halfW,
          treadPaint,
        );
      }

      // Centered uphill arrow
      final sA = flight.ascending ? flight.sStart : flight.sEnd;
      final sB = flight.ascending ? flight.sEnd : flight.sStart;
      final midS = (sA + sB) * 0.5;
      final midSample = ArchitectPathwayGeometry.sampleAtRatio(
        pathway,
        (midS / len).clamp(0.0, 1.0),
      );
      final dir = flight.ascending ? midSample.tangent : -midSample.tangent;
      final arrowHalf = math.min(flight.sEnd - flight.sStart, 1.2) * 0.35;
      final tail = midSample.center - dir * arrowHalf;
      final tip = midSample.center + dir * arrowHalf;
      canvas.drawLine(tail, tip, arrowPaint);
      final headLen = math.min(0.16, arrowHalf * 0.55);
      final perp = Offset(-dir.dy, dir.dx);
      canvas.drawLine(tip, tip - dir * headLen + perp * (headLen * 0.65), arrowPaint);
      canvas.drawLine(tip, tip - dir * headLen - perp * (headLen * 0.65), arrowPaint);
    }
    canvas.restore();
  }

  /// Draws endpoint leader handles, perpendicular edge-pull leader handle,
  /// and stair-group sliding leader handles for a selected pathway segment.
  static void drawSelectedPathwayHandles({
    required Canvas canvas,
    required ArchitectPathway pathway,
    required List<ArchitectPathway> visiblePathways,
    required double zoomScale,
    required double handleOffsetLength,
    (Offset, Offset)? activeLeaderLine,
  }) {
    if (!pathway.isSegment) return;
    final draftingScale = math.max(zoomScale, 80.0);
    const endpointColor = Color(0xFF00BCD4);
    const edgeColor = Color(0xFFFF9800);
    const stairColor = Color(0xFF14B8A6);

    for (final pt in [pathway.startPoint, pathway.endPoint]) {
      canvas.drawCircle(pt, 3.5 / draftingScale, Paint()..color = endpointColor);
    }

    final clearance = (handleOffsetLength > 0 ? handleOffsetLength : 50.0) / zoomScale;

    void drawGrip(Offset anchor, Offset grip, Color color) {
      final bg = Paint()
        ..color = const Color(0x66000000)
        ..strokeWidth = 2.6 / draftingScale
        ..style = PaintingStyle.stroke;
      final fg = Paint()
        ..color = color
        ..strokeWidth = 1.6 / draftingScale
        ..style = PaintingStyle.stroke;
      canvas.drawLine(anchor, grip, bg);
      canvas.drawLine(anchor, grip, fg);
      canvas.drawCircle(
        grip,
        5.5 / draftingScale,
        Paint()..color = const Color(0xFF1E1E26),
      );
      canvas.drawCircle(
        grip,
        5.5 / draftingScale,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 / draftingScale,
      );
      canvas.drawCircle(grip, 2.5 / draftingScale, Paint()..color = color);
    }

    if (handleOffsetLength > 0) {
      // 1. Endpoint leader grips
      final uStart = pathway.tangentAt(0.0);
      final uEnd = pathway.tangentAt(1.0);
      drawGrip(pathway.startPoint, pathway.startPoint - uStart * clearance, endpointColor);
      drawGrip(pathway.endPoint, pathway.endPoint + uEnd * clearance, endpointColor);

      // 2. Perpendicular edge-pull leader grip (on left side clear of curb)
      final midSample = ArchitectPathwayGeometry.sampleAtRatio(pathway, 0.5);
      final edgeAnchor = midSample.center + midSample.normal * pathway.leftExtent;
      final edgeGrip =
          midSample.center + midSample.normal * (pathway.leftExtent + clearance);
      canvas.drawCircle(edgeAnchor, 3.0 / draftingScale, Paint()..color = edgeColor);
      drawGrip(edgeAnchor, edgeGrip, edgeColor);

      // 3. Stair-group leader grips (on right side clear of curb)
      final fitted = pathway.stairGroups.isEmpty
          ? pathway
          : ArchitectPathwayNetwork.withStairLandings(
              pathway,
              ArchitectPathwayNetwork.resolveCorners(
                visiblePathways,
                pathwayId: pathway.id,
              ),
            );
      for (final g in fitted.stairGroups) {
        final h = ArchitectPathwayGeometry.stairGroupHandle(
          pathway,
          g,
          zoomScale,
          offsetLengthPx: handleOffsetLength,
        );
        canvas.drawCircle(h.anchor, 3.0 / draftingScale, Paint()..color = stairColor);
        drawGrip(h.anchor, h.handle, stairColor);
      }
    }

    if (activeLeaderLine != null) {
      final (from, to) = activeLeaderLine;
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = const Color(0xFF00E5FF)
          ..strokeWidth = 1.8 / draftingScale
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(from, 3.5 / draftingScale, Paint()..color = const Color(0xFF00E5FF));
      canvas.drawCircle(to, 8.0 / draftingScale, Paint()..color = const Color(0x3300E5FF));
      canvas.drawCircle(
        to,
        5.5 / draftingScale,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 / draftingScale,
      );
      canvas.drawCircle(to, 3.0 / draftingScale, Paint()..color = const Color(0xFF00E5FF));
    }
  }

  /// Offset touch-grip point for a selected terrain spot elevation.
  /// Placed below the cross so the elevation label (upper-right) stays clear.
  static Offset spotOffsetHandle(Offset position, double clearance) =>
      position + Offset(0, clearance);

  /// Draws the selection dot and offset touch-grip handle for a selected spot.
  static void drawSelectedSpotHandles({
    required Canvas canvas,
    required ArchitectTerrainSpot spot,
    required double zoomScale,
    required double handleOffsetLength,
  }) {
    final draftingScale = math.max(zoomScale, 80.0);
    const color = Color(0xFF00BCD4);
    canvas.drawCircle(spot.position, 3.5 / draftingScale, Paint()..color = color);
    if (handleOffsetLength <= 0) return;
    final handle = spotOffsetHandle(spot.position, handleOffsetLength / zoomScale);
    canvas.drawLine(
      spot.position,
      handle,
      Paint()
        ..color = const Color(0xFF00E5FF)
        ..strokeWidth = 1.6 / draftingScale
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      handle,
      5.5 / draftingScale,
      Paint()..color = const Color(0xFF1E1E26),
    );
    canvas.drawCircle(
      handle,
      5.5 / draftingScale,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 / draftingScale,
    );
    canvas.drawCircle(handle, 2.5 / draftingScale, Paint()..color = color);
  }

// === SECTION: [SEC-05-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_DRAW_STREETS] Core Operations & Helpers: `drawStreets`, `_drawCurbJointTicks`, `_pavingHatchPattern`, `_pavingFillTint` (4 methods) ---
  static void _drawCurbJointTicks({
    required Canvas canvas,
    required List<Offset> innerEdge,
    required List<Offset> outerEdge,
    required double zoomScale,
    required Color color,
  }) {
    final count = math.min(innerEdge.length, outerEdge.length);
    if (count < 2) return;
    final jointPaint = Paint()
      ..color = color
      ..strokeWidth = 0.75 / zoomScale
      ..style = PaintingStyle.stroke;
    const jointSpacing = 1.0;
    for (int i = 0; i < count - 1; i++) {
      final aIn = innerEdge[i];
      final bIn = innerEdge[i + 1];
      final aOut = outerEdge[i];
      final bOut = outerEdge[i + 1];
      final segLen = (bIn - aIn).distance;
      if (segLen < 0.25) continue;
      for (double d = jointSpacing; d < segLen - 0.15; d += jointSpacing) {
        final t = d / segLen;
        final p1 = Offset.lerp(aIn, bIn, t)!;
        final p2 = Offset.lerp(aOut, bOut, t)!;
        canvas.drawLine(p1, p2, jointPaint);
      }
    }
  }

  static Color _pavingFillTint(ArchitectPavingMaterial material) =>
      switch (material) {
        ArchitectPavingMaterial.stoneSlabs => const Color(0x1494A3B8),
        ArchitectPavingMaterial.cobblePavers => const Color(0x1478716C),
        ArchitectPavingMaterial.timberDecking => const Color(0x16B45309),
        ArchitectPavingMaterial.gravel => const Color(0x12A8A29E),
        ArchitectPavingMaterial.asphalt => const Color(0x18475569),
        ArchitectPavingMaterial.grassGrid => const Color(0x1415803D),
      };

  static ArchitectHatchPattern? _pavingHatchPattern(
    ArchitectPavingMaterial material,
  ) => switch (material) {
    ArchitectPavingMaterial.stoneSlabs =>
      ArchitectHatchPattern.presets.firstWhere((p) => p.id == 'cross'),
    ArchitectPavingMaterial.cobblePavers =>
      ArchitectHatchPattern.presets.firstWhere((p) => p.id == 'brick'),
    ArchitectPavingMaterial.timberDecking =>
      ArchitectHatchPattern.presets.firstWhere((p) => p.id == 'wood'),
    ArchitectPavingMaterial.gravel || ArchitectPavingMaterial.asphalt =>
      ArchitectHatchPattern.presets.firstWhere((p) => p.id == 'dots'),
    ArchitectPavingMaterial.grassGrid =>
      ArchitectHatchPattern.presets.firstWhere((p) => p.id == 'diagonalCross'),
  };

  // ===========================================================================
  // 2b. STREETS / ROADS WITH SIDEWALKS & MARKINGS IN 2D PLAN
  // ===========================================================================

  static void drawStreets({
    required Canvas canvas,
    required ArchitectProject project,
    required ArchitectStorey storey,
    required double zoomScale,
    required Set<String> selectedIds,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
  }) {
    final visibleStreets = storey.streets
        .where(
          (s) =>
              s.points.length >= 2 &&
              project.isElementVisible(s.id, ArchitectLayer.streetLayerId),
        )
        .toList();
    if (visibleStreets.isEmpty) return;

    final unitsPerMm = project.dimensionScale.paperToModel(1.0);
    final hatchVisible = _screenClipBounds(canvas);

    for (final street in visibleStreets) {
      architectDrawingSources(canvas, {street.id}, 'siteStreet');
      final isSelected = selectedIds.contains(street.id);
      final roadPoly = street.roadwayPolygon;
      if (roadPoly.length < 3) continue;

      final roadPath = _polygonPath(roadPoly, closed: street.closed);

      // 1. Asphalt Roadway Bed Fill
      canvas.drawPath(
        roadPath,
        Paint()
          ..color = isSelected
              ? const Color(0x282563EB)
              : const Color(0xFF334155).withValues(alpha: 0.18)
          ..style = PaintingStyle.fill,
      );

      // 2. Asphalt Hatch (subtle dots/texture)
      final roadHatch = _pavingHatchPattern(street.roadMaterial);
      if (roadHatch != null && unitsPerMm > 0) {
        architectDrawingSources(canvas, {street.id}, 'siteStreetHatch');
        final hatchPath = ArchitectHatchGeometry.path(
          boundary: roadPath,
          pattern: roadHatch,
          unitsPerMm: unitsPerMm,
          scale: 1.5,
          visibleBounds: hatchVisible,
        );
        canvas.save();
        canvas.clipPath(roadPath);
        canvas.drawPath(
          hatchPath,
          Paint()
            ..color = const Color(0xFF475569).withValues(alpha: 0.28)
            ..strokeWidth = 0.65 / zoomScale
            ..style = PaintingStyle.stroke,
        );
        canvas.restore();
        architectDrawingSources(canvas, {street.id}, 'siteStreet');
      }

      // 3. Roadway Outer Edge Stroke
      canvas.drawPath(
        roadPath,
        Paint()
          ..color = isSelected
              ? const Color(0xFF2563EB)
              : const Color(0xFF1E293B)
          ..strokeWidth = (isSelected ? 1.8 : 1.2) / zoomScale
          ..style = PaintingStyle.stroke,
      );

      // 4. Sidewalks (Left and Right)
      for (final swPoly in [
        street.leftSidewalkPolygon,
        street.rightSidewalkPolygon,
      ]) {
        if (swPoly.length < 3) continue;
        final swPath = _polygonPath(swPoly, closed: street.closed);

        canvas.drawPath(
          swPath,
          Paint()
            ..color = isSelected
                ? const Color(0x202563EB)
                : _pavingFillTint(street.sidewalkMaterial)
            ..style = PaintingStyle.fill,
        );

        final swHatch = _pavingHatchPattern(street.sidewalkMaterial);
        if (swHatch != null && unitsPerMm > 0) {
          architectDrawingSources(canvas, {street.id}, 'siteStreetHatch');
          final hatchPath = ArchitectHatchGeometry.path(
            boundary: swPath,
            pattern: swHatch,
            unitsPerMm: unitsPerMm,
            scale: 1.0,
            visibleBounds: hatchVisible,
          );
          canvas.save();
          canvas.clipPath(swPath);
          canvas.drawPath(
            hatchPath,
            Paint()
              ..color = const Color(0xFF475569).withValues(alpha: 0.35)
              ..strokeWidth = 0.65 / zoomScale
              ..style = PaintingStyle.stroke,
          );
          canvas.restore();
          architectDrawingSources(canvas, {street.id}, 'siteStreet');
        }

        canvas.drawPath(
          swPath,
          Paint()
            ..color = isSelected
                ? const Color(0xFF2563EB)
                : const Color(0xFF64748B)
            ..strokeWidth = (isSelected ? 1.4 : 0.9) / zoomScale
            ..style = PaintingStyle.stroke,
        );
      }

      // 5. Curbs (Left and Right)
      final curbFillPaint = Paint()
        ..color = isSelected
            ? const Color(0x382563EB)
            : const Color(0xFFD6D3D1).withValues(alpha: 0.75)
        ..style = PaintingStyle.fill;
      final curbStrokePaint = Paint()
        ..color = isSelected
            ? const Color(0xFF2563EB)
            : const Color(0xFF334155)
        ..strokeWidth = (isSelected ? 1.6 : 1.0) / zoomScale
        ..style = PaintingStyle.stroke;

      for (final curbPoly in [
        street.leftCurbPolygon,
        street.rightCurbPolygon,
      ]) {
        if (curbPoly.length < 3) continue;
        final curbPath = _polygonPath(curbPoly, closed: street.closed);
        canvas.drawPath(curbPath, curbFillPaint);
        canvas.drawPath(curbPath, curbStrokePaint);

        final halfLen = curbPoly.length ~/ 2;
        if (halfLen >= 2) {
          canvas.save();
          canvas.clipPath(curbPath);
          _drawCurbJointTicks(
            canvas: canvas,
            innerEdge: curbPoly.sublist(0, halfLen),
            outerEdge: curbPoly.sublist(halfLen).reversed.toList(),
            zoomScale: zoomScale,
            color: curbStrokePaint.color.withValues(alpha: 0.55),
          );
          canvas.restore();
        }
      }

      // 6. Road Markings (traffic white paint along centerline)
      _drawRoadMarkings(
        canvas: canvas,
        street: street,
        zoomScale: zoomScale,
      );
    }
  }

// === SECTION: [SEC-06-PAINT] CANVAS PAINTING & GEOMETRY RENDERING ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_DRAW_SINGLE] Canvas Painting & Geometry Rendering: `_drawSingleSiteFence`, `_drawRoadMarkings`, `drawSiteFences` (3 methods) ---
  static void _drawRoadMarkings({
    required Canvas canvas,
    required ArchitectStreet street,
    required double zoomScale,
  }) {
    if (street.markingStyle == ArchitectRoadMarkingStyle.none ||
        street.points.length < 2) {
      return;
    }

    final markWidth = street.markingWidth > 1e-4
        ? street.markingWidth
        : 0.12;
    final markingColor = const Color(0xFFFFFFFF);

    final linePaint = Paint()
      ..color = markingColor
      ..strokeWidth = markWidth
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;

    switch (street.markingStyle) {
      case ArchitectRoadMarkingStyle.solid:
        final path = Path();
        path.moveTo(street.points.first.dx, street.points.first.dy);
        for (int i = 1; i < street.points.length; i++) {
          path.lineTo(street.points[i].dx, street.points[i].dy);
        }
        if (street.closed && street.points.length >= 3) {
          path.close();
        }
        canvas.drawPath(path, linePaint);

      case ArchitectRoadMarkingStyle.doubleSolid:
        final spacing = 0.16;
        final leftLine = ArchitectPathway.offsetChain(
          street.points,
          spacing * 0.5,
          closed: street.closed,
        );
        final rightLine = ArchitectPathway.offsetChain(
          street.points,
          -spacing * 0.5,
          closed: street.closed,
        );
        final doublePaint = Paint()
          ..color = markingColor
          ..strokeWidth = markWidth * 0.75
          ..strokeCap = StrokeCap.square
          ..style = PaintingStyle.stroke;

        void drawPolyline(List<Offset> pts) {
          if (pts.length < 2) return;
          final p = Path()..moveTo(pts.first.dx, pts.first.dy);
          for (int i = 1; i < pts.length; i++) {
            p.lineTo(pts[i].dx, pts[i].dy);
          }
          if (street.closed && pts.length >= 3) p.close();
          canvas.drawPath(p, doublePaint);
        }
        drawPolyline(leftLine);
        drawPolyline(rightLine);

      case ArchitectRoadMarkingStyle.dashed:
        const dashLen = 2.0;
        const gapLen = 2.0;
        const cycleLen = dashLen + gapLen;

        double accumDist = 0.0;
        final pts = street.closed
            ? [...street.points, street.points.first]
            : street.points;

        for (int i = 0; i < pts.length - 1; i++) {
          final p0 = pts[i];
          final p1 = pts[i + 1];
          final segVec = p1 - p0;
          final segLen = segVec.distance;
          if (segLen < 1e-4) continue;
          final dir = segVec / segLen;

          double s = 0.0;
          while (s < segLen) {
            final phase = (accumDist + s) % cycleLen;
            if (phase < dashLen) {
              final remDash = dashLen - phase;
              final run = math.min(remDash, segLen - s);
              final startPt = p0 + dir * s;
              final endPt = p0 + dir * (s + run);
              canvas.drawLine(startPt, endPt, linePaint);
              s += run;
            } else {
              final remGap = cycleLen - phase;
              final run = math.min(remGap, segLen - s);
              s += run;
            }
          }
          accumDist += segLen;
        }

      case ArchitectRoadMarkingStyle.none:
        break;
    }
  }

  // ===========================================================================
  // 3. SITE FENCES, GABIONS & RETAINING WALLS IN 2D PLAN
  // ===========================================================================

  static void drawSiteFences({
    required Canvas canvas,
    required ArchitectProject project,
    required ArchitectStorey storey,
    required double zoomScale,
    required Set<String> selectedIds,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
  }) {
    for (final fence in storey.siteFences) {
      if (fence.points.length < 2) continue;
      if (!project.isElementVisible(fence.id, ArchitectLayer.pathwayLayerId)) {
        continue;
      }
      _drawSingleSiteFence(
        canvas: canvas,
        fence: fence,
        zoomScale: zoomScale,
        isSelected: selectedIds.contains(fence.id),
      );
    }
  }

  static void _drawSingleSiteFence({
    required Canvas canvas,
    required ArchitectSiteFence fence,
    required double zoomScale,
    required bool isSelected,
  }) {
    architectDrawingSources(canvas, {fence.id}, 'siteFence');
    final halfT = fence.thickness * 0.5;
    final leftChain = ArchitectPathway.offsetChain(
      fence.points,
      halfT,
      closed: fence.closed,
    );
    final rightChain = ArchitectPathway.offsetChain(
      fence.points,
      -halfT,
      closed: fence.closed,
    );
    final bodyPoly = <Offset>[...leftChain, ...rightChain.reversed];
    if (bodyPoly.length < 3) return;
    final bodyPath = _polygonPath(bodyPoly, closed: true);

    final strokeColor = isSelected
        ? const Color(0xFF2563EB)
        : const Color(0xFF1E293B);
    final fillPaint = Paint()
      ..color = isSelected
          ? const Color(0x282563EB)
          : switch (fence.preset) {
              ArchitectSiteFencePreset.gabionFence ||
              ArchitectSiteFencePreset.gabionRetaining =>
                const Color(0x2278716C),
              ArchitectSiteFencePreset.rcRetaining => const Color(0x2464748B),
              ArchitectSiteFencePreset.piersAndSlats => const Color(0x1CB45309),
              _ => const Color(0x1864748B),
            }
      ..style = PaintingStyle.fill;

    canvas.drawPath(bodyPath, fillPaint);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = strokeColor
        ..strokeWidth = (isSelected ? 2.0 : 1.35) / zoomScale
        ..style = PaintingStyle.stroke,
    );

    // Preset-specific internal detail in 2D plan
    final detailPaint = Paint()
      ..color = strokeColor.withValues(alpha: 0.72)
      ..strokeWidth = 0.85 / zoomScale
      ..style = PaintingStyle.stroke;

    switch (fence.preset) {
      case ArchitectSiteFencePreset.gabionFence:
      case ArchitectSiteFencePreset.gabionRetaining:
        // Draw gabion basket compartments & stone cells
        canvas.save();
        canvas.clipPath(bodyPath);
        for (int i = 0; i < fence.points.length - 1; i++) {
          final a = fence.points[i];
          final b = fence.points[i + 1];
          final d = b - a;
          final len = d.distance;
          if (len < 0.1) continue;
          final u = d / len;
          final n = Offset(-u.dy, u.dx);
          for (double s = 0.20; s < len - 0.12; s += 0.28) {
            final center = a + u * s;
            canvas.drawCircle(
              center + n * (halfT * 0.35),
              halfT * 0.32,
              detailPaint,
            );
            canvas.drawCircle(
              center - n * (halfT * 0.35),
              halfT * 0.30,
              detailPaint,
            );
          }
          for (double s = 1.0; s < len - 0.15; s += 1.0) {
            final p = a + u * s;
            canvas.drawLine(p - n * halfT, p + n * halfT, detailPaint);
          }
        }
        canvas.restore();

      case ArchitectSiteFencePreset.rcRetaining:
        // Dashed footing heel line on one side + concrete diagonal ticks
        final heelOffset = ArchitectPathway.offsetChain(
          fence.points,
          halfT + 0.35,
          closed: fence.closed,
        );
        final heelPath = _polygonPath(heelOffset, closed: fence.closed);
        _drawDashedPath(
          canvas,
          heelPath,
          detailPaint,
          dashLength: 0.25,
          gapLength: 0.15,
        );

      case ArchitectSiteFencePreset.modernLouvers:
        // Angled 45-degree louver blades along centerline
        for (int i = 0; i < fence.points.length - 1; i++) {
          final a = fence.points[i];
          final b = fence.points[i + 1];
          final d = b - a;
          final len = d.distance;
          if (len < 0.15) continue;
          final u = d / len;
          final n = Offset(-u.dy, u.dx);
          for (double s = 0.20; s < len - 0.15; s += 0.25) {
            final c = a + u * s;
            canvas.drawLine(
              c - u * 0.06 - n * (halfT * 0.7),
              c + u * 0.06 + n * (halfT * 0.7),
              detailPaint,
            );
          }
        }

      case ArchitectSiteFencePreset.piersAndSlats:
      case ArchitectSiteFencePreset.classicIron:
        // Centerline slat/rail stroke
        final centerPath = _polygonPath(fence.points, closed: fence.closed);
        canvas.drawPath(centerPath, detailPaint);
    }

    // Draw piers / posts for post-based fences
    if (fence.preset != ArchitectSiteFencePreset.rcRetaining &&
        fence.preset != ArchitectSiteFencePreset.gabionRetaining) {
      final pierHalf = switch (fence.preset) {
        ArchitectSiteFencePreset.piersAndSlats => math.max(halfT * 1.3, 0.19),
        ArchitectSiteFencePreset.classicIron => math.max(halfT * 1.25, 0.18),
        ArchitectSiteFencePreset.modernLouvers => math.max(halfT * 1.1, 0.08),
        _ => halfT * 1.05,
      };
      final pierFill = Paint()
        ..color = isSelected
            ? const Color(0xFF93C5FD)
            : const Color(0xFFE2E8F0)
        ..style = PaintingStyle.fill;
      final pierStroke = Paint()
        ..color = strokeColor
        ..strokeWidth = (isSelected ? 1.8 : 1.3) / zoomScale
        ..style = PaintingStyle.stroke;

      for (final (pierCenter, _) in fence.pierPositions) {
        final rect = Rect.fromCenter(
          center: pierCenter,
          width: pierHalf * 2,
          height: pierHalf * 2,
        );
        canvas.drawRect(rect, pierFill);
        canvas.drawRect(rect, pierStroke);
      }
    }
  }

  // ===========================================================================
  // 4. VEGETATION IN 2D PLAN & 2D ELEVATION / SECTION
  // ===========================================================================

// === SECTION: [SEC-07-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_DRAW_PLAN] Core Operations & Helpers: `drawPlanVegetationItem`, `drawVegetation` (2 methods) ---
  static void drawVegetation({
    required Canvas canvas,
    required ArchitectProject project,
    required ArchitectStorey storey,
    required double zoomScale,
    required Set<String> selectedIds,
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
  }) {
    for (final item in storey.vegetation) {
      if (!project.isElementVisible(
        item.id,
        ArchitectLayer.vegetationLayerId,
      )) {
        continue;
      }
      drawPlanVegetationItem(
        canvas: canvas,
        item: item,
        zoomScale: zoomScale,
        isSelected: selectedIds.contains(item.id),
      );
    }
  }

  static void drawPlanVegetationItem({
    required Canvas canvas,
    required ArchitectVegetationItem item,
    required double zoomScale,
    required bool isSelected,
  }) {
    final isHedge =
        item.species == ArchitectPlantSpecies.trimmedHedge &&
        item.points.length >= 2;
    architectDrawingSources(
      canvas,
      {item.id},
      'vegetation',
      blockTag: isHedge
          ? null
          : 'veg:${item.species.name}:${item.crownDiameter.toStringAsFixed(3)}:${item.rotation.toStringAsFixed(2)}',
    );
    final strokeColor = isSelected
        ? const Color(0xFF2563EB)
        : const Color(0xFF1E3A2F);
    final innerColor = isSelected
        ? const Color(0xFF3B82F6)
        : const Color(0xFF3B5E4C);
    final fillColor = isSelected
        ? const Color(0x222563EB)
        : const Color(0x102E6B3E);

    if (item.species == ArchitectPlantSpecies.trimmedHedge &&
        item.points.length >= 2) {
      _drawPlanHedge(
        canvas: canvas,
        item: item,
        zoomScale: zoomScale,
        strokeColor: strokeColor,
        innerColor: innerColor,
        fillColor: fillColor,
      );
      return;
    }

    final center = item.position;
    final r = (item.crownDiameter * 0.5).clamp(0.25, 12.0);

    // Subtle ground drop-shadow arc (south-east offset, print-safe thin stroke)
    final shadowPaint = Paint()
      ..color = const Color(0x180F172A)
      ..strokeWidth = (r * 0.08).clamp(1.2 / zoomScale, 4.0 / zoomScale)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center + Offset(r * 0.08, r * 0.08), radius: r),
      -math.pi * 0.15,
      math.pi * 0.85,
      false,
      shadowPaint,
    );

    final outlinePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = (isSelected ? 2.0 : 1.35) / zoomScale
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final detailPaint = Paint()
      ..color = innerColor.withValues(alpha: 0.72)
      ..strokeWidth = 0.85 / zoomScale
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(item.rotationRad);

    switch (item.species) {
      case ArchitectPlantSpecies.deciduousCanopy:
        final crown = _scallopedCirclePath(
          radius: r,
          lobes: 12,
          lobeDepth: r * 0.085,
        );
        canvas.drawPath(crown, fillPaint);
        canvas.drawPath(crown, outlinePaint);
        // Delicate architectural branching Y-twigs
        for (int i = 0; i < 6; i++) {
          final a = i * math.pi / 3 + 0.2;
          final mainEnd = Offset(math.cos(a) * r * 0.68, math.sin(a) * r * 0.68);
          final forkBase = Offset(
            math.cos(a) * r * 0.36,
            math.sin(a) * r * 0.36,
          );
          final fork1 = Offset(
            math.cos(a + 0.35) * r * 0.58,
            math.sin(a + 0.35) * r * 0.58,
          );
          final fork2 = Offset(
            math.cos(a - 0.32) * r * 0.52,
            math.sin(a - 0.32) * r * 0.52,
          );
          canvas.drawLine(Offset.zero, mainEnd, detailPaint);
          canvas.drawLine(forkBase, fork1, detailPaint);
          canvas.drawLine(forkBase, fork2, detailPaint);
        }
        canvas.drawCircle(
          Offset.zero,
          (r * 0.06).clamp(0.04, 0.16),
          outlinePaint,
        );

      case ArchitectPlantSpecies.deciduousMinimal:
        final outer = Path()
          ..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
        canvas.drawPath(outer, fillPaint);
        canvas.drawPath(outer, outlinePaint);
        // Fine perimeter foliage ticks + inner dashed ring + center cross
        for (int i = 0; i < 24; i++) {
          final a = i * (2 * math.pi / 24);
          final rIn = r * (i.isEven ? 0.86 : 0.91);
          canvas.drawLine(
            Offset(math.cos(a) * rIn, math.sin(a) * rIn),
            Offset(math.cos(a) * r, math.sin(a) * r),
            detailPaint,
          );
        }
        final cross = r * 0.14;
        canvas.drawLine(Offset(-cross, 0), Offset(cross, 0), detailPaint);
        canvas.drawLine(Offset(0, -cross), Offset(0, cross), detailPaint);

      case ArchitectPlantSpecies.coniferPine:
        final outerStar = _starburstPath(
          outerRadius: r,
          innerRadius: r * 0.74,
          points: 18,
        );
        final innerStar = _starburstPath(
          outerRadius: r * 0.56,
          innerRadius: r * 0.38,
          points: 12,
          phaseRad: 0.18,
        );
        canvas.drawPath(outerStar, fillPaint);
        canvas.drawPath(outerStar, outlinePaint);
        canvas.drawPath(innerStar, detailPaint);
        canvas.drawCircle(Offset.zero, r * 0.08, detailPaint);

      case ArchitectPlantSpecies.columnarCypress:
        final outer = _scallopedCirclePath(
          radius: r,
          lobes: 16,
          lobeDepth: r * 0.06,
        );
        final inner = _scallopedCirclePath(
          radius: r * 0.58,
          lobes: 12,
          lobeDepth: r * 0.05,
        );
        canvas.drawPath(outer, fillPaint);
        canvas.drawPath(outer, outlinePaint);
        canvas.drawPath(inner, detailPaint);
        for (int i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            Offset(math.cos(a) * r * 0.18, math.sin(a) * r * 0.18),
            Offset(math.cos(a) * r * 0.55, math.sin(a) * r * 0.55),
            detailPaint,
          );
        }

      case ArchitectPlantSpecies.ornamentalPalm:
        final fronds = Path();
        const frondCount = 7;
        for (int i = 0; i < frondCount; i++) {
          final a = i * (2 * math.pi / frondCount);
          final tip = Offset(math.cos(a) * r, math.sin(a) * r);
          final leftCtrl = Offset(
            math.cos(a - 0.26) * r * 0.62,
            math.sin(a - 0.26) * r * 0.62,
          );
          final rightCtrl = Offset(
            math.cos(a + 0.26) * r * 0.62,
            math.sin(a + 0.26) * r * 0.62,
          );
          fronds.moveTo(0, 0);
          fronds.quadraticBezierTo(leftCtrl.dx, leftCtrl.dy, tip.dx, tip.dy);
          fronds.quadraticBezierTo(rightCtrl.dx, rightCtrl.dy, 0, 0);
          canvas.drawLine(Offset.zero, tip * 0.92, detailPaint);
        }
        canvas.drawPath(fronds, fillPaint);
        canvas.drawPath(fronds, outlinePaint);
        canvas.drawCircle(Offset.zero, r * 0.11, outlinePaint);

      case ArchitectPlantSpecies.shrubCluster:
        final subCenters = [
          Offset(-r * 0.26, -r * 0.16),
          Offset(r * 0.28, -r * 0.12),
          Offset(0, r * 0.26),
        ];
        final radii = [r * 0.64, r * 0.58, r * 0.62];
        Path combined = Path();
        for (int i = 0; i < subCenters.length; i++) {
          final bush = _scallopedCirclePath(
            radius: radii[i],
            lobes: 10,
            lobeDepth: radii[i] * 0.09,
          ).shift(subCenters[i]);
          combined = _safePathOp(PathOperation.union, combined, bush);
        }
        canvas.drawPath(combined, fillPaint);
        canvas.drawPath(combined, outlinePaint);
        for (final c in subCenters) {
          for (int k = 0; k < 5; k++) {
            final a = k * (2 * math.pi / 5);
            canvas.drawLine(
              c,
              c + Offset(math.cos(a) * r * 0.25, math.sin(a) * r * 0.25),
              detailPaint,
            );
          }
        }

      case ArchitectPlantSpecies.trimmedHedge:
        final crown = _scallopedCirclePath(
          radius: r,
          lobes: 12,
          lobeDepth: r * 0.08,
        );
        canvas.drawPath(crown, fillPaint);
        canvas.drawPath(crown, outlinePaint);

      case ArchitectPlantSpecies.artisticLowPoly:
        // Stylized 7-sided faceted polygon crown with internal faceted triangulation
        final polyPath = Path();
        const facetSides = 7;
        final outerPts = <Offset>[];
        for (int i = 0; i < facetSides; i++) {
          final a = i * (2 * math.pi / facetSides) - math.pi / 2;
          final facetR = r * (i.isEven ? 1.0 : 0.88);
          outerPts.add(Offset(math.cos(a) * facetR, math.sin(a) * facetR));
        }
        polyPath.addPolygon(outerPts, true);
        canvas.drawPath(polyPath, fillPaint);
        canvas.drawPath(polyPath, outlinePaint);
        for (final p in outerPts) {
          canvas.drawLine(Offset.zero, p, detailPaint);
        }
        canvas.drawCircle(Offset.zero, (r * 0.12).clamp(0.06, 0.22), outlinePaint);
    }

    canvas.restore();
  }

// === SECTION: [SEC-08-PAINT] CANVAS PAINTING & GEOMETRY RENDERING ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_ELEVATION_PLANT] Canvas Painting & Geometry Rendering: `buildElevationPlantPaths`, `_drawPlanHedge` (2 methods) ---
  static void _drawPlanHedge({
    required Canvas canvas,
    required ArchitectVegetationItem item,
    required double zoomScale,
    required Color strokeColor,
    required Color innerColor,
    required Color fillColor,
  }) {
    final halfW = (item.hedgeWidth * 0.5).clamp(0.15, 2.0);
    final left = ArchitectPathway.offsetChain(item.points, halfW);
    final right = ArchitectPathway.offsetChain(item.points, -halfW);
    final poly = <Offset>[...left, ...right.reversed];
    if (poly.length < 3) return;
    final path = _polygonPath(poly, closed: true);

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..strokeWidth = 1.35 / zoomScale
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    // Center woody stem + diagonal foliage texture ticks inside hedge
    final detailPaint = Paint()
      ..color = innerColor.withValues(alpha: 0.65)
      ..strokeWidth = 0.85 / zoomScale
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < item.points.length - 1; i++) {
      final a = item.points[i];
      final b = item.points[i + 1];
      final d = b - a;
      final len = d.distance;
      if (len < 0.1) continue;
      final u = d / len;
      final n = Offset(-u.dy, u.dx);
      canvas.drawLine(a, b, detailPaint);
      for (double s = 0.25; s < len - 0.15; s += 0.35) {
        final base = a + u * s;
        canvas.drawLine(
          base,
          base + u * (halfW * 0.45) + n * (halfW * 0.72),
          detailPaint,
        );
        canvas.drawLine(
          base + u * 0.12,
          base + u * (0.12 + halfW * 0.45) - n * (halfW * 0.72),
          detailPaint,
        );
      }
    }
  }

  /// Generates clean, architectural 2D vector elevation/section paths for a plant
  /// centered at `(stationX, groundZ)` in section/elevation view space `(x, z)`.
  static ArchitectElevationPlantPaths buildElevationPlantPaths({
    required ArchitectVegetationItem item,
    required double stationX,
    required double groundZ,
    double? projectedSpanWidth,
  }) {
    final canopyFill = Path();
    final canopyOutline = Path();
    final trunkAndBranches = Path();

    final h = item.height.clamp(0.4, 25.0);
    final w = (projectedSpanWidth ?? item.crownDiameter).clamp(0.4, 20.0);
    final halfW = w * 0.5;

    switch (item.species) {
      case ArchitectPlantSpecies.deciduousCanopy:
      case ArchitectPlantSpecies.deciduousMinimal:
        final trunkTopZ = groundZ + h * 0.38;
        final crownCenterZ = groundZ + h * 0.62;
        final rx = halfW;
        final ry = h * 0.38;
        final trunkHalfW = (w * 0.045).clamp(0.04, 0.18);

        // Trunk + Y-branches
        trunkAndBranches.moveTo(stationX - trunkHalfW, groundZ);
        trunkAndBranches.lineTo(stationX - trunkHalfW * 0.7, trunkTopZ);
        trunkAndBranches.lineTo(stationX + trunkHalfW * 0.7, trunkTopZ);
        trunkAndBranches.lineTo(stationX + trunkHalfW, groundZ);

        trunkAndBranches.moveTo(stationX, groundZ + h * 0.26);
        trunkAndBranches.lineTo(stationX - rx * 0.42, crownCenterZ + ry * 0.15);
        trunkAndBranches.moveTo(stationX, groundZ + h * 0.30);
        trunkAndBranches.lineTo(stationX + rx * 0.40, crownCenterZ + ry * 0.20);
        trunkAndBranches.moveTo(stationX, trunkTopZ);
        trunkAndBranches.lineTo(stationX, crownCenterZ + ry * 0.48);

        if (item.species == ArchitectPlantSpecies.deciduousMinimal) {
          final oval = Rect.fromCenter(
            center: Offset(stationX, crownCenterZ),
            width: rx * 2,
            height: ry * 2,
          );
          canopyFill.addOval(oval);
          canopyOutline.addOval(oval);
        } else {
          final cloud = _elevationScallopedCrown(
            centerX: stationX,
            centerZ: crownCenterZ,
            rx: rx,
            ry: ry,
            lobes: 12,
          );
          canopyFill.addPath(cloud, Offset.zero);
          canopyOutline.addPath(cloud, Offset.zero);
        }

      case ArchitectPlantSpecies.coniferPine:
        final trunkTopZ = groundZ + h * 0.22;
        final trunkHalfW = (w * 0.04).clamp(0.04, 0.15);
        trunkAndBranches.addRect(
          Rect.fromLTRB(
            stationX - trunkHalfW,
            groundZ,
            stationX + trunkHalfW,
            trunkTopZ,
          ),
        );
        // 4 tiered conifer boughs
        const tiers = 4;
        for (int t = 0; t < tiers; t++) {
          final frac = t / tiers;
          final tierBottomZ = groundZ + h * (0.16 + frac * 0.56);
          final tierTopZ = groundZ + h * (0.45 + frac * 0.55);
          final tierHalfW = halfW * (1.0 - frac * 0.58);
          final tierPath = Path()
            ..moveTo(stationX, tierTopZ)
            ..lineTo(stationX - tierHalfW, tierBottomZ)
            ..quadraticBezierTo(
              stationX,
              tierBottomZ - h * 0.04,
              stationX + tierHalfW,
              tierBottomZ,
            )
            ..close();
          canopyFill.addPath(tierPath, Offset.zero);
          canopyOutline.addPath(tierPath, Offset.zero);
        }

      case ArchitectPlantSpecies.columnarCypress:
        final baseZ = groundZ + h * 0.06;
        final trunkHalfW = (w * 0.05).clamp(0.03, 0.10);
        trunkAndBranches.addRect(
          Rect.fromLTRB(
            stationX - trunkHalfW,
            groundZ,
            stationX + trunkHalfW,
            baseZ,
          ),
        );
        final flame = Path()
          ..moveTo(stationX, groundZ + h)
          ..cubicTo(
            stationX - halfW * 0.85,
            groundZ + h * 0.72,
            stationX - halfW * 1.05,
            groundZ + h * 0.25,
            stationX - halfW * 0.45,
            baseZ,
          )
          ..lineTo(stationX + halfW * 0.45, baseZ)
          ..cubicTo(
            stationX + halfW * 1.05,
            groundZ + h * 0.25,
            stationX + halfW * 0.85,
            groundZ + h * 0.72,
            stationX,
            groundZ + h,
          )
          ..close();
        canopyFill.addPath(flame, Offset.zero);
        canopyOutline.addPath(flame, Offset.zero);

      case ArchitectPlantSpecies.ornamentalPalm:
        final crownZ = groundZ + h * 0.76;
        final trunkW = (w * 0.055).clamp(0.05, 0.18);
        trunkAndBranches.moveTo(stationX - trunkW, groundZ);
        trunkAndBranches.quadraticBezierTo(
          stationX + trunkW * 0.5,
          groundZ + h * 0.38,
          stationX - trunkW * 0.4,
          crownZ,
        );
        trunkAndBranches.lineTo(stationX + trunkW * 0.4, crownZ);
        trunkAndBranches.quadraticBezierTo(
          stationX + trunkW * 1.3,
          groundZ + h * 0.38,
          stationX + trunkW,
          groundZ,
        );
        trunkAndBranches.close();

        for (final angle in [-1.15, -0.65, -0.20, 0.20, 0.65, 1.15]) {
          final tipX = stationX + math.sin(angle) * halfW;
          final tipZ = crownZ + math.cos(angle * 0.8) * (h * 0.22) -
              angle.abs() * (h * 0.10);
          final ctrlX = stationX + math.sin(angle) * halfW * 0.55;
          final ctrlZ = crownZ + h * 0.24;
          final frond = Path()
            ..moveTo(stationX, crownZ)
            ..quadraticBezierTo(ctrlX, ctrlZ, tipX, tipZ)
            ..quadraticBezierTo(
              ctrlX,
              ctrlZ - h * 0.06,
              stationX,
              crownZ - h * 0.02,
            )
            ..close();
          canopyFill.addPath(frond, Offset.zero);
          canopyOutline.addPath(frond, Offset.zero);
        }

      case ArchitectPlantSpecies.artisticLowPoly:
        final trunkTopZ = groundZ + h * 0.42;
        final crownBaseZ = groundZ + h * 0.35;
        final crownTopZ = groundZ + h;
        final trunkW = (w * 0.05).clamp(0.05, 0.16);

        // Low-poly faceted tapered trunk with root flare buttresses
        trunkAndBranches.moveTo(stationX - trunkW * 1.8, groundZ);
        trunkAndBranches.lineTo(stationX - trunkW * 0.6, trunkTopZ);
        trunkAndBranches.lineTo(stationX + trunkW * 0.6, trunkTopZ);
        trunkAndBranches.lineTo(stationX + trunkW * 1.8, groundZ);
        trunkAndBranches.close();

        // Faceted low-poly crown contour
        final crownPoly = Path()
          ..moveTo(stationX, crownTopZ)
          ..lineTo(stationX + halfW * 0.82, groundZ + h * 0.80)
          ..lineTo(stationX + halfW, groundZ + h * 0.55)
          ..lineTo(stationX + halfW * 0.45, crownBaseZ)
          ..lineTo(stationX - halfW * 0.45, crownBaseZ)
          ..lineTo(stationX - halfW, groundZ + h * 0.52)
          ..lineTo(stationX - halfW * 0.85, groundZ + h * 0.78)
          ..close();
        canopyFill.addPath(crownPoly, Offset.zero);
        canopyOutline.addPath(crownPoly, Offset.zero);

      case ArchitectPlantSpecies.shrubCluster:
      case ArchitectPlantSpecies.trimmedHedge:
        final rRect = RRect.fromRectAndCorners(
          Rect.fromLTRB(
            stationX - halfW,
            groundZ,
            stationX + halfW,
            groundZ + h,
          ),
          topLeft: Radius.circular(
            item.species == ArchitectPlantSpecies.trimmedHedge
                ? h * 0.18
                : h * 0.55,
          ),
          topRight: Radius.circular(
            item.species == ArchitectPlantSpecies.trimmedHedge
                ? h * 0.18
                : h * 0.55,
          ),
        );
        canopyFill.addRRect(rRect);
        canopyOutline.addRRect(rRect);
    }

    return ArchitectElevationPlantPaths(
      canopyFill: canopyFill,
      canopyOutline: canopyOutline,
      trunkAndBranches: trunkAndBranches,
    );
  }

  // ===========================================================================
  // 5. ACTIVE DRAFTING PREVIEW IN 2D PLAN
  // ===========================================================================

// === SECTION: [SEC-09-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_DRAW_ACTIVE] Core Operations & Helpers: `drawActiveLandscapeDraft`, `drawPickedContourPreview`, `_elevationScallopedCrown`, `_scallopedCirclePath` (5 methods) ---
  static void drawActiveLandscapeDraft({
    required Canvas canvas,
    required List<Offset> draftPoints,
    required Offset? cursorWorld,
    required double zoomScale,
    required Color accentColor,
    double previewWidth = 0.0,
    bool showCurbs = false,
    bool showLeftCurb = true,
    bool showRightCurb = true,
    double centerOffset = 0.0,
    bool isClosedPolygon = false,
    double curbWidth = 0.15,
    double? previewRadius,
    bool isRectangleDraft = false,
    bool isSplineDraft = false,
    bool isClosedSpline = false,
    bool canSnapToStart = false,
    ArchitectPathway? prevChainedPathway,
    double draftArcBulge = 0.0,
    PathwayReferenceLine draftReferenceLine = PathwayReferenceLine.center,
    ArchitectPathwayCurbMode draftCurbMode = ArchitectPathwayCurbMode.both,
  }) {
    final pts = <Offset>[
      ...draftPoints,
      if (cursorWorld != null &&
          (draftPoints.isEmpty ||
              (draftPoints.last - cursorWorld).distance > 1e-4))
        cursorWorld,
    ];

    final strokePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 1.8 / zoomScale
      ..style = PaintingStyle.stroke;
    final fillPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    if (previewRadius != null && cursorWorld != null && draftPoints.isEmpty) {
      canvas.drawCircle(cursorWorld, previewRadius, fillPaint);
      canvas.drawCircle(cursorWorld, previewRadius, strokePaint);
      return;
    }

    if (pts.isEmpty) return;

    if (isRectangleDraft && pts.length >= 2) {
      final a = pts.first;
      final b = pts.last;
      final rect = Rect.fromPoints(a, b);
      final rectPath = Path()..addRect(rect);
      canvas.drawPath(rectPath, fillPaint);
      _drawDashedPath(
        canvas,
        rectPath,
        strokePaint,
        dashLength: 0.30,
        gapLength: 0.15,
      );
      final handleRadius = 4.0 / zoomScale;
      final dotPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(a, handleRadius, dotPaint);
      canvas.drawCircle(b, handleRadius, dotPaint);
      return;
    }

    if (pts.length >= 2 && previewWidth > 0.05) {
      if (isClosedPolygon && pts.length >= 3) {
        final polyPath = _polygonPath(pts, closed: true);
        canvas.drawPath(polyPath, fillPaint);
        canvas.drawPath(polyPath, strokePaint);
        if (showCurbs && curbWidth > 0.01) {
          final outer = ArchitectPathway.offsetChain(pts, curbWidth, closed: true);
          canvas.drawPath(
            _polygonPath(outer, closed: true),
            Paint()
              ..color = accentColor.withValues(alpha: 0.65)
              ..strokeWidth = 1.1 / zoomScale
              ..style = PaintingStyle.stroke,
          );
        }
      } else if (pts.length == 2 && (draftArcBulge.abs() > 1e-4 || prevChainedPathway != null)) {
        final liveSeg = ArchitectPathway(
          id: 'live_draft_seg',
          points: pts,
          width: previewWidth,
          curbMode: showCurbs ? draftCurbMode : ArchitectPathwayCurbMode.none,
          curbWidth: curbWidth,
          referenceLine: draftReferenceLine,
          arcBulge: draftArcBulge,
        );
        var path = _polygonPath(liveSeg.pavingPolygon, closed: true);
        final corners = prevChainedPathway != null
            ? ArchitectPathwayNetwork.resolveCorners([prevChainedPathway, liveSeg])
            : const <ArchitectPathwayCorner>[];
        for (final c in corners) {
          path = _safePathOp(PathOperation.union, path, c.pavingCorner);
        }
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        if (showCurbs && curbWidth > 0.01) {
          var curbPath = Path();
          for (final cp in [liveSeg.leftCurbPolygon, liveSeg.rightCurbPolygon]) {
            if (cp.length >= 3) {
              curbPath = _safePathOp(
                PathOperation.union,
                curbPath,
                _polygonPath(cp, closed: true),
              );
            }
          }
          for (final c in corners) {
            for (final cc in c.curbCorners) {
              curbPath = _safePathOp(PathOperation.union, curbPath, cc.path);
            }
          }
          curbPath = _safePathOp(PathOperation.difference, curbPath, path);
          if (!curbPath.getBounds().isEmpty) {
            canvas.drawPath(
              curbPath,
              Paint()
                ..color = accentColor.withValues(alpha: 0.65)
                ..strokeWidth = 1.1 / zoomScale
                ..style = PaintingStyle.stroke,
            );
          }
        }
        if (centerOffset.abs() > 1e-4 || draftArcBulge.abs() > 1e-4) {
          _drawDashedPath(
            canvas,
            liveSeg.isCurved
                ? liveSeg.arc!.toPath()
                : _polygonPath(pts, closed: false),
            Paint()
              ..color = const Color(0xFF00E5FF)
              ..strokeWidth = 1.8 / zoomScale
              ..style = PaintingStyle.stroke,
            dashLength: 0.25,
            gapLength: 0.12,
          );
        }
      } else {
        final centerPts = centerOffset.abs() > 1e-6
            ? ArchitectPathway.offsetChain(pts, centerOffset)
            : pts;
        final halfW = previewWidth * 0.5;
        final left = ArchitectPathway.offsetChain(centerPts, halfW);
        final right = ArchitectPathway.offsetChain(centerPts, -halfW);
        final poly = <Offset>[...left, ...right.reversed];
        final path = _polygonPath(poly, closed: true);
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);

        if (showCurbs && curbWidth > 0.01) {
          final curbPaint = Paint()
            ..color = accentColor.withValues(alpha: 0.65)
            ..strokeWidth = 1.1 / zoomScale
            ..style = PaintingStyle.stroke;
          if (showLeftCurb) {
            final leftOuter = ArchitectPathway.offsetChain(
              centerPts,
              halfW + curbWidth,
            );
            canvas.drawPath(_polygonPath(leftOuter, closed: false), curbPaint);
          }
          if (showRightCurb) {
            final rightOuter = ArchitectPathway.offsetChain(
              centerPts,
              -(halfW + curbWidth),
            );
            canvas.drawPath(_polygonPath(rightOuter, closed: false), curbPaint);
          }
        }
        if (centerOffset.abs() > 1e-4) {
          _drawDashedPath(
            canvas,
            _polygonPath(pts, closed: false),
            Paint()
              ..color = const Color(0xFF00E5FF)
              ..strokeWidth = 1.8 / zoomScale
              ..style = PaintingStyle.stroke,
            dashLength: 0.25,
            gapLength: 0.12,
          );
        }
      }
    } else if (pts.length >= 2) {
      final path = (isSplineDraft && pts.length >= 3)
          ? ArchitectSplineGeometry.generatePath(pts, closed: isClosedSpline)
          : _polygonPath(pts, closed: false);
      _drawDashedPath(
        canvas,
        path,
        strokePaint,
        dashLength: 0.30,
        gapLength: 0.15,
      );
    }

    final handleRadius = 4.0 / zoomScale;
    final dotPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    for (final p in pts) {
      canvas.drawCircle(p, handleRadius, dotPaint);
    }
    if (canSnapToStart && draftPoints.length >= 3) {
      final first = draftPoints.first;
      final snappedToStart =
          cursorWorld != null && (cursorWorld - first).distance <= 1e-3;
      canvas.drawCircle(
        first,
        (snappedToStart ? 9.0 : 6.5) / zoomScale,
        Paint()
          ..color = snappedToStart ? const Color(0xFF00E5FF) : accentColor
          ..strokeWidth = (snappedToStart ? 2.2 : 1.5) / zoomScale
          ..style = PaintingStyle.stroke,
      );
    }
  }

  /// Draws the live highlight for a CAD underlay contour detected under the lifted pointer.
  static void drawPickedContourPreview({
    required Canvas canvas,
    required ArchitectPickedContourCandidate candidate,
    required double zoomScale,
  }) {
    if (candidate.points.length < 2) return;
    final path = ArchitectSplineGeometry.generatePath(
      candidate.points,
      closed: candidate.closed,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x5500E5FF)
        ..strokeWidth = 6.0 / zoomScale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF00E5FF)
        ..strokeWidth = 2.4 / zoomScale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    if (candidate.anchorPoint != null) {
      canvas.drawCircle(
        candidate.anchorPoint!,
        5.0 / zoomScale,
        Paint()
          ..color = const Color(0xFF00E5FF)
          ..style = PaintingStyle.fill,
      );
    }
  }

  // ===========================================================================
  // INTERNAL GEOMETRY & VECTOR HELPERS
  // ===========================================================================

  static Path _polygonPath(List<Offset> pts, {required bool closed}) {
    final path = Path();
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    if (closed && pts.length >= 3) path.close();
    return path;
  }

  static Path _scallopedCirclePath({
    required double radius,
    required int lobes,
    required double lobeDepth,
  }) {
    final path = Path();
    final step = (2 * math.pi) / lobes;
    final rVal = radius - lobeDepth;
    final start = Offset(rVal, 0);
    path.moveTo(start.dx, start.dy);
    for (int i = 0; i < lobes; i++) {
      final aMid = (i + 0.5) * step;
      final aEnd = (i + 1) * step;
      final ctrl = Offset(
        math.cos(aMid) * (radius + lobeDepth * 0.8),
        math.sin(aMid) * (radius + lobeDepth * 0.8),
      );
      final end = Offset(math.cos(aEnd) * rVal, math.sin(aEnd) * rVal);
      path.quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    }
    path.close();
    return path;
  }

  static Path _elevationScallopedCrown({
    required double centerX,
    required double centerZ,
    required double rx,
    required double ry,
    required int lobes,
  }) {
    final path = Path();
    final step = (2 * math.pi) / lobes;
    path.moveTo(centerX + rx * 0.92, centerZ);
    for (int i = 0; i < lobes; i++) {
      final aMid = (i + 0.5) * step;
      final aEnd = (i + 1) * step;
      final ctrl = Offset(
        centerX + math.cos(aMid) * rx * 1.08,
        centerZ + math.sin(aMid) * ry * 1.08,
      );
      final end = Offset(
        centerX + math.cos(aEnd) * rx * 0.92,
        centerZ + math.sin(aEnd) * ry * 0.92,
      );
      path.quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    }
    path.close();
    return path;
  }

// === SECTION: [SEC-10-DIMS] DIMENSIONS, TEXT & ANNOTATIONS ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_DIMS_ANNOT] Dimensions, Text & Annotations: `_drawSmallLabel`, `_starburstPath`, `_drawDashedPath`, `_safePathOp` (5 methods) ---
  static Path _starburstPath({
    required double outerRadius,
    required double innerRadius,
    required int points,
    double phaseRad = 0.0,
  }) {
    final path = Path();
    final step = math.pi / points;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerRadius : innerRadius;
      final a = phaseRad + i * step;
      final p = Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  static Rect? _screenClipBounds(Canvas canvas) {
    if (canvas is ArchitectVectorCanvas ||
        ArchitectTextScope.current?.publication == true) {
      return null;
    }
    final clip = canvas.getLocalClipBounds();
    return clip.isFinite && !clip.isEmpty ? clip : null;
  }

  static Rect _pointsBounds(List<Offset> points) {
    var minX = points.first.dx;
    var maxX = points.first.dx;
    var minY = points.first.dy;
    var maxY = points.first.dy;
    for (var i = 1; i < points.length; i++) {
      final p = points[i];
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    architectDrawStyledPath(
      canvas,
      path,
      paint,
      lineType: dashLength >= 0.30 ? 'DASHED' : 'HIDDEN',
      dashPattern: [dashLength, gapLength],
    );
  }

  static bool _drawSmallLabel({
    required Canvas canvas,
    required String text,
    required Offset worldPos,
    required double zoomScale,
    required Color color,
    String? elementId,
    ArchitectAnnotationRole role = ArchitectAnnotationRole.site,
    bool badge = false,
    Color? badgeBackground,
    Path? contourMask,
    List<Rect>? contourLabels,
  }) {
    final scope = ArchitectTextScope.current;
    final publication = scope?.publication == true;
    final fontSize = badge
        ? (11.0 / zoomScale).clamp(0.14, 1.40)
        : (10.5 / zoomScale).clamp(0.12, 0.55);
    final tp = ArchitectTextPainter(
      elementId: elementId,
      role: role,
      modelScale: scope != null ? 1 : null,
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: publication
              ? FontWeight.normal
              : badge
              ? FontWeight.w700
              : FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final viewRot = scope?.viewRotationRad ?? 0.0;
    final topLeft = publication
        ? Offset(-tp.width / 2, -tp.height - .2 * scope!.denominator / 1000)
        : Offset(-tp.width / 2, -tp.height / 2);
    if (badge && contourLabels != null) {
      final c = math.cos(viewRot), s = math.sin(viewRot);
      Offset world(Offset p) =>
          worldPos + Offset(c * p.dx + s * p.dy, -s * p.dx + c * p.dy);
      final paperAnchor = Offset(
        c * worldPos.dx - s * worldPos.dy,
        s * worldPos.dx + c * worldPos.dy,
      );
      final area = (topLeft & tp.size).inflate(.35 * scope!.denominator / 1000);
      final paperArea = area.shift(paperAnchor);
      if (contourLabels.any(paperArea.overlaps)) return false;
      if (contourMask != null) {
        final labelPath = Path()
          ..addPolygon(
            [
              area.topLeft,
              area.topRight,
              area.bottomRight,
              area.bottomLeft,
            ].map(world).toList(),
            true,
          );
        if (contourMask.getBounds().overlaps(labelPath.getBounds()) &&
            !Path.combine(
              PathOperation.intersect,
              contourMask,
              labelPath,
            ).getBounds().isEmpty) {
          return false;
        }
      }
      contourLabels.add(paperArea);
    }
    canvas.save();
    canvas.translate(worldPos.dx, worldPos.dy);
    if (viewRot.abs() > 1e-6) canvas.rotate(-viewRot);
    if (badge) {
      final padX = fontSize * 0.28;
      final padY = fontSize * 0.14;
      final rect = Rect.fromLTWH(
        topLeft.dx - padX,
        topLeft.dy - padY,
        tp.width + padX * 2,
        tp.height + padY * 2,
      );
      final rrect = RRect.fromRectAndRadius(
        rect,
        Radius.circular(fontSize * 0.22),
      );
      if (scope == null) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = badgeBackground ?? const Color(0xE6FFFFFF)
            ..style = PaintingStyle.fill,
        );
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = color.withValues(alpha: 0.45)
            ..strokeWidth = 0.8 / zoomScale
            ..style = PaintingStyle.stroke,
        );
      }
      tp.paint(canvas, topLeft);
      canvas.restore();
      return true;
    }
    tp.paint(canvas, Offset.zero);
    canvas.restore();
    return true;
  }

  static Path _safePathOp(PathOperation op, Path a, Path b) {
    try {
      return Path.combine(op, a, b);
    } catch (_) {
      return a;
    }
  }

  // ===========================================================================
  // BUILDING SITE UNDERLAY (EXTERIOR CONTOUR, ENTRANCES & OVERHANGS)
  // ===========================================================================

  /// Draws the ground-contact building exterior perimeter, entrance door markers,
  /// and light dashed upper-storey erkers/balconies for the Terrain / Site plan.
  static List<List<Offset>> siteBuildingPerimeter(ArchitectProject project) {
    final groundStorey = project.groundBuildingStorey;
    if (groundStorey == null) return const [];
    final walls = groundStorey.walls.where((w) => !w.isParapet).toList();
    if (walls.isEmpty) return const [];
    return ArchitectRoofPainterHelper.outerPerimeterLoops(walls);
  }

// === SECTION: [SEC-11-PARSE] PARSING, SERIALIZATION & UNDERLAYS ===
// --- SUBSECTION: [TAG:ARCH_PAINTER_PARSER_IO] Parsing, Serialization & Underlays: `drawBuildingSiteUnderlay`, `_drawSiteEntranceMarker`, `_isNearOuterLoops`, `_pointToSegmentDistance` (4 methods) ---
  static List<List<Offset>> drawBuildingSiteUnderlay({
    required Canvas canvas,
    required ArchitectProject project,
    required double zoomScale,
    required ArchitectCanvasPalette palette,
    List<List<Offset>>? outerLoops,
  }) {
    final groundStorey = project.groundBuildingStorey;
    if (groundStorey == null) return const [];
    final walls = groundStorey.walls.where((w) => !w.isParapet).toList();
    if (walls.isEmpty) return const [];

    outerLoops ??= ArchitectRoofPainterHelper.outerPerimeterLoops(walls);
    if (outerLoops.isEmpty) return const [];

    final scope = ArchitectTextScope.current;
    final publication = scope?.publication == true;
    final paperColor = publication ? ArchitectPaperStyle.paper : palette.background;
    final inkColor = palette.foreground(ArchitectPaperStyle.ink);
    final outlineWidth = publication
        ? 0.25 * (scope!.denominator / 1000)
        : (1.7 / zoomScale);

    final footprintPath = Path();
    for (final loop in outerLoops) {
      if (loop.length >= 3) {
        footprintPath.addPolygon(loop, true);
      }
    }

    architectDrawingSources(
      canvas,
      walls.map((w) => w.id),
      'siteBuildingOutline',
    );
    canvas.drawPath(
      footprintPath,
      Paint()
        ..color = paperColor.withValues(alpha: 0.88)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      footprintPath,
      Paint()
        ..color = inkColor
        ..strokeWidth = outlineWidth
        ..strokeJoin = StrokeJoin.miter
        ..style = PaintingStyle.stroke,
    );

    // Mark exterior doors / building entrances along the outer perimeter
    for (final wall in walls) {
      if (wall.doors.isEmpty || wall.location == ArchitectWallLocation.interior) {
        continue;
      }
      final threshold = wall.thickness * 0.65 + 0.12;
      for (final door in wall.doors) {
        final center = wall.centerPointAt(door.offsetRatio);
        if (!_isNearOuterLoops(center, outerLoops, threshold)) continue;

        final tangent = wall.tangentAt(door.offsetRatio);
        final rawNormal = wall.normalAt(door.offsetRatio);
        final probeDist = wall.thickness * 0.5 + 0.20;
        final plusIn = outerLoops.any(
          (l) => BimPolygonGeometry.contains(l, center + rawNormal * probeDist),
        );
        final minusIn = outerLoops.any(
          (l) => BimPolygonGeometry.contains(l, center - rawNormal * probeDist),
        );
        final outwardNormal = (!plusIn && minusIn)
            ? rawNormal
            : ((plusIn && !minusIn) ? -rawNormal : wall.exteriorNormal);

        _drawSiteEntranceMarker(
          canvas: canvas,
          center: center,
          tangent: tangent,
          outwardNormal: outwardNormal,
          doorWidth: door.width,
          wallThickness: wall.thickness,
          zoomScale: zoomScale,
          publication: publication,
          denominator: scope?.denominator ?? 200,
          inkColor: inkColor,
          paperColor: paperColor,
          doorId: door.id,
        );
      }
    }

    // Light dashed projection for upper-storey erkers and balconies (no roof lines)
    final overhangs = ArchitectOverhangDetector.detectSiteOverhangs(
      project,
      groundStorey,
    );
    if (overhangs.isNotEmpty) {
      ArchitectOverhangPainterHelper.drawOverhangs(
        canvas: canvas,
        palette: palette,
        overhangs: overhangs,
        zoomScale: zoomScale,
        l10n: null,
        isSiteContext: true,
      );
    }
    return outerLoops;
  }

  static void _drawSiteEntranceMarker({
    required Canvas canvas,
    required Offset center,
    required Offset tangent,
    required Offset outwardNormal,
    required double doorWidth,
    required double wallThickness,
    required double zoomScale,
    required bool publication,
    required int denominator,
    required Color inkColor,
    required Color paperColor,
    required String doorId,
  }) {
    architectDrawingSources(canvas, {doorId}, 'siteEntrance');
    final halfW = math.max(0.25, doorWidth * 0.5);
    final outerFaceCenter = center + outwardNormal * (wallThickness * 0.5);
    final jambA = outerFaceCenter - tangent * halfW;
    final jambB = outerFaceCenter + tangent * halfW;
    final tickDepth = math.min(wallThickness * 0.45, 0.14);

    // Clear opening break + jamb ticks on the outer perimeter
    final breakPaint = Paint()
      ..color = paperColor
      ..strokeWidth = publication
          ? 0.45 * (denominator / 1000)
          : (2.8 / zoomScale)
      ..strokeCap = StrokeCap.butt
      ..style = PaintingStyle.stroke;
    canvas.drawLine(jambA, jambB, breakPaint);

    final tickPaint = Paint()
      ..color = inkColor
      ..strokeWidth = publication
          ? 0.22 * (denominator / 1000)
          : (1.4 / zoomScale)
      ..style = PaintingStyle.stroke;
    canvas.drawLine(jambA - outwardNormal * tickDepth, jambA, tickPaint);
    canvas.drawLine(jambB - outwardNormal * tickDepth, jambB, tickPaint);

    // Architectural entrance pointer outside the door pointing toward the entrance
    final tip = outerFaceCenter + outwardNormal * 0.08;
    final tail = outerFaceCenter + outwardNormal * 0.50;
    final wingBase = tip + outwardNormal * 0.22;
    const halfBase = 0.16;
    canvas.drawLine(tail, tip, tickPaint);
    canvas.drawLine(tip, wingBase + tangent * halfBase, tickPaint);
    canvas.drawLine(tip, wingBase - tangent * halfBase, tickPaint);
  }

  static bool _isNearOuterLoops(
    Offset pt,
    List<List<Offset>> loops,
    double maxDist,
  ) {
    for (final loop in loops) {
      if (loop.length < 2) continue;
      for (var i = 0; i < loop.length; i++) {
        final a = loop[i];
        final b = loop[(i + 1) % loop.length];
        if (_pointToSegmentDistance(pt, a, b) <= maxDist) return true;
      }
    }
    return false;
  }

  static double _pointToSegmentDistance(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.distanceSquared;
    if (lenSq < 1e-12) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
        .clamp(0.0, 1.0);
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }
}
