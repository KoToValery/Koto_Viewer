import '../services/architect_ellipse_geometry.dart';
import '../services/architect_spline_geometry.dart';
import 'architect_annotation_layout.dart';
import 'architect_component_opening_painter.dart';
import 'architect_line_presentation.dart';
import 'architect_level_symbol_geometry.dart';
import '../models/architect_contour.dart';
import '../models/architect_line_style.dart';
import 'architect_hatch_geometry.dart';
import 'architect_line_pattern.dart';
import 'architect_vector_scene.dart';
import '../../../core/l10n/l10n_extensions.dart';
import 'architect_stair_plan_painter.dart';
import 'architect_canvas_palette.dart';
import 'architect_underlay_presentation.dart';
// === SECTION: ARCHITECTURAL ELEMENTS PAINTER HELPER ===
import 'dart:math' as math;
import 'architect_polygon_painter.dart';
import 'package:flutter/material.dart';
import '../../dxf_viewer/models/dxf_models.dart';
import '../../dxf_viewer/rendering/dxf_quadtree.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';
import '../models/architect_grid_axis.dart';
import '../services/component_geometry_cache.dart';
import '../services/component_library_service.dart';
import '../services/architect_plan_level.dart';
import '../services/architect_slab_geometry.dart';
import '../services/architect_service_geometry.dart';
import 'architect_2d_painter.dart';
import 'architect_dimension_layout.dart';

// ============================================================================
// MASTER ARCHITECT ELEMENTS PAINTER HELPER LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_elements_painter_helper.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-DIMENSIONS] [TAG:ARCH_DIMENSION_LABELS] Dimension lines and outward text
// [SEC-ANNOTATIONS] [TAG:ARCH_ELEMENT_LABELS] Level markers and drafted text
// ============================================================================

/// Canvas painter helper for specialized architectural drawing elements
/// (windows, columns, beams, slabs, openings, stairs, annotations, dimensions, and CAD underlays).
class ArchitectElementsPainterHelper {
  ArchitectElementsPainterHelper._();
  static final _indexes = Expando<DxfQuadTree>();
  static final _paths = Expando<Path>();

  // ===========================================================================
  // 1. CAD UNDERLAY (DXF/DWG BACKGROUND)
  // ===========================================================================

  static void drawUnderlay({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required DxfDocument? underlayDoc,
    required double zoomScale,
    required Map<String, bool> layerVisibility,
    Offset sourceOrigin = Offset.zero,
    Rect? visibleRect,
    double? opacity,
    bool useOriginalColors = false,
    bool useOriginalLineweights = false,
  }) {
    if (underlayDoc == null || underlayDoc.entities.isEmpty) return;
    architectDrawingSources(canvas, const [], 'underlay');

    final presentation = ArchitectUnderlayPresentation(
      palette: palette, zoomScale: zoomScale, opacity: opacity,
      useOriginalColors: useOriginalColors,
      useOriginalLineweights: useOriginalLineweights,
    );

    final entities = visibleRect == null
        ? underlayDoc.entities
        : (_indexes[underlayDoc] ??=
                  underlayDoc.spatialIndex ??
                  DxfQuadTree.build(
                    underlayDoc.entities,
                    underlayDoc.blocks,
                    underlayDoc.bounds,
                  ))
              .query(visibleRect);
    for (final entity in entities) {
      final layer = underlayDoc.layers[entity.layer];
      if (entity.isPaperSpace ||
          !(layerVisibility[entity.layer] ??
              (layer == null || (layer.isVisible && !layer.isFrozen)))) {
        continue;
      }

      final underlayPaint = presentation.pen(entity, layer);

      if (entity is DxfLine) {
        canvas.drawLine(
          entity.p1 - sourceOrigin,
          entity.p2 - sourceOrigin,
          underlayPaint,
        );
      } else if (entity case DxfLwPolyline(:final vertices, :final isClosed) ||
          DxfPolyline(:final vertices, :final isClosed)) {
        if (vertices.length < 2) continue;
        final canCache = sourceOrigin == Offset.zero;
        var path = canCache ? _paths[entity] : null;
        if (path == null) {
          path = Path()..moveTo(
            vertices.first.x - sourceOrigin.dx,
            vertices.first.y - sourceOrigin.dy,
          );
          for (var i = 1; i < vertices.length; i++) {
            path.lineTo(
              vertices[i].x - sourceOrigin.dx,
              vertices[i].y - sourceOrigin.dy,
            );
          }
          if (isClosed) path.close();
          if (canCache) _paths[entity] = path;
        }
        canvas.drawPath(path, underlayPaint);
      } else if (entity is DxfCircle) {
        canvas.drawCircle(
          entity.center - sourceOrigin,
          entity.radius,
          underlayPaint,
        );
      } else if (entity is DxfArc) {
        final rect = Rect.fromCircle(
          center: entity.center - sourceOrigin,
          radius: entity.radius,
        );
        final startAngle = entity.startAngleDeg * math.pi / 180.0;
        double sweepAngle =
            (entity.endAngleDeg - entity.startAngleDeg) * math.pi / 180.0;
        if (sweepAngle < 0) sweepAngle += 2 * math.pi;
        canvas.drawArc(rect, startAngle, sweepAngle, false, underlayPaint);
      }
    }
  }

  // ===========================================================================
  // 2. SLABS
  // ===========================================================================

  static void drawSlabs({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    ArchitectProject? project,
    required double zoomScale,
    String? selectedElementId,
  }) {
    final slabFillPaint = Paint()
      ..color = const Color(0x1F78909C)
      ..style = PaintingStyle.fill;

    final slabBorderPaint = Paint()
      ..color = palette.foreground(const Color(0xFF546E7A))
      ..strokeWidth = 1.4 / zoomScale
      ..style = PaintingStyle.stroke;

    for (final slab in storey.slabs) {
      architectDrawingSources(canvas, {slab.id}, 'slabs');
      if (slab.polygon.length < 3) continue;
      final isSelected = slab.id == selectedElementId;
      final border = isSelected
          ? (Paint()
              ..color = const Color(0xFF00E5FF)
              ..strokeWidth = 2.5 / zoomScale
              ..style = PaintingStyle.stroke)
          : slabBorderPaint;

      final path = ArchitectContour.path(
        slab.polygon,
        ArchitectSlabGeometry.holes(storey, slab, project: project),
        bulges: slab.bulges,
      );

      if (isSelected) canvas.drawPath(path, slabFillPaint);
      canvas.drawPath(path, border);
    }
  }

  // ===========================================================================
  // 3. BEAMS
  // ===========================================================================

  static void drawBeams({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    required double zoomScale,
    String? selectedElementId,
  }) {
    for (final beam in storey.beams) {
      architectDrawingSources(canvas, {beam.id}, 'beams');
      final isSelected = beam.id == selectedElementId;
      final isCut = beam.isCutAt(storey.cutPlaneHeight);
      final isOverhead = beam.isOverheadAt(storey.cutPlaneHeight);
      final strokeW = isSelected
          ? 2.2
          : (isCut
                ? ArchitectLineWeights.cutHeavy
                : (isOverhead
                      ? ArchitectLineWeights.overhead
                      : ArchitectLineWeights.projection));

      final paint = Paint()
        ..color = isSelected
            ? const Color(0xFF00E5FF)
            : palette.foreground(const Color(0xFF37474F))
        ..strokeWidth = strokeW / zoomScale
        ..style = PaintingStyle.stroke;

      final corners = beam.polygonCorners;
      final path = Path()
        ..moveTo(corners[0].dx, corners[0].dy)
        ..lineTo(corners[1].dx, corners[1].dy)
        ..lineTo(corners[2].dx, corners[2].dy)
        ..lineTo(corners[3].dx, corners[3].dy)
        ..close();

      canvas.drawPath(path, paint);

      // Centerline
      canvas.drawLine(beam.startPoint, beam.endPoint, paint);

      // Clean upslope direction chevron when beam is inclined
      if (beam.slopeDegrees.abs() > 1e-3 && beam.length > 0.35) {
        final dir = beam.slopeDegrees > 0 ? beam.unitVector : -beam.unitVector;
        final n = beam.normalVector;
        final chevronSize = math.min(beam.width * 0.35, 0.14).clamp(0.05, 0.14);
        final tip =
            beam.startPoint +
            beam.unitVector * (beam.length * 0.5) +
            dir * math.max(beam.length * 0.38, beam.length * 0.5 - 0.18);
        canvas.drawLine(
          tip - dir * chevronSize + n * (chevronSize * 0.7),
          tip,
          paint,
        );
        canvas.drawLine(
          tip - dir * chevronSize - n * (chevronSize * 0.7),
          tip,
          paint,
        );
      }

      if (ArchitectTextScope.current != null || zoomScale > 15.0) {
        final mid = (beam.startPoint + beam.endPoint) / 2.0;
        canvas.save();
        canvas.translate(mid.dx, mid.dy);
        canvas.rotate(ArchitectDimensionLayout.textAngle(beam.unitVector));
        final scope = ArchitectTextScope.current;
        final fontSize =
            scope?.fontSize(beam.id, ArchitectAnnotationRole.ordinary) ??
            11 * ArchitectPaperStyle.annotationScale;
        final tp = ArchitectTextPainter(
          elementId: beam.id,
          role: ArchitectAnnotationRole.ordinary,
          modelScale: 1,
          text: TextSpan(
            text: beam.label,
            style: TextStyle(
              color: isSelected
                  ? const Color(0xFF00E5FF)
                  : palette.foreground(const Color(0xFF263238)),
              fontFamily: 'ArchitectNoto',
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        // Like column lettering, fit the designation to the physical element.
        final fit = math.min(
          1.0,
          math.min(
            beam.width * .8 / math.max(tp.height, .0001),
            beam.length * .8 / math.max(tp.width, .0001),
          ),
        );
        canvas.scale(fit);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }
  }

  // ===========================================================================
  // 4. COLUMNS
  // ===========================================================================

  static void drawColumns({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    required double zoomScale,
    String? selectedElementId,
  }) {
    for (final col in storey.columns) {
      col.paint2D(
        palette: palette,
        canvas: canvas,
        zoomScale: zoomScale,
        isSelected: col.id == selectedElementId,
        cutPlaneHeight: storey.cutPlaneHeight,
        defaultStoreyHeight: storey.height,
      );
    }
  }

  // ===========================================================================
  // 5. OPENINGS / SHAFTS
  // ===========================================================================

  static void drawOpenings({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    required double zoomScale,
    String? selectedElementId,
    bool ceilingPlan = false,
    AppLocalizations? l10n,
  }) {
    final borderPaint = Paint()
      ..color = palette.foreground(ArchitectPaperStyle.ink)
      ..strokeWidth = ArchitectLinePresentation.stroke(
        zoomScale,
        .25,
        pixels: 1.2,
        canvas: canvas,
      )
      ..style = PaintingStyle.stroke;
    final markPaint = Paint()
      ..color = palette.foreground(ArchitectPaperStyle.rule)
      ..strokeWidth = ArchitectLinePresentation.stroke(
        zoomScale,
        .13,
        pixels: .65,
        canvas: canvas,
      )
      ..style = PaintingStyle.stroke;
    for (final opening in storey.openings) {
      if (opening.boundary.length < 3) continue;
      architectDrawingSources(canvas, {opening.id}, 'openings');
      final path = Path()..addPolygon(opening.boundary, true);
      final selected = opening.id == selectedElementId;
      final outline = selected
          ? (Paint()
              ..color = const Color(0xff00e5ff)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2 / zoomScale)
          : borderPaint;
      final bounds = path.getBounds();
      if (opening.inCeiling && !ceilingPlan) {
        architectDrawStyledPath(
          canvas,
          path,
          outline,
          lineType: 'DASHED',
          dashPattern: [6 / zoomScale, 4 / zoomScale],
        );
        if (l10n != null) {
          final text = ArchitectTextPainter(
            elementId: opening.id,
            role: ArchitectAnnotationRole.opening,
            modelScale: 1,
            text: TextSpan(
              text: l10n.architectToolOpening,
              style: TextStyle(
                color: outline.color,
                fontFamily: 'ArchitectNoto',
                fontSize: 12 * ArchitectPaperStyle.annotationScale,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          text.paint(canvas, bounds.center - Offset(text.width, text.height) / 2);
        }
        continue;
      }
      architectDrawKnockout(
        canvas,
        path,
        ArchitectLinePresentation.paper(canvas)
            ? Colors.white
            : palette.background,
      );
      canvas.drawPath(path, outline);
      canvas.save();
      canvas.clipPath(path);
      if (opening.type == OpeningType.circular) {
        final center = bounds.center;
        final r = math.min(bounds.width, bounds.height) * .18;
        canvas.drawLine(
          center - Offset(r, 0),
          center + Offset(r, 0),
          markPaint,
        );
        canvas.drawLine(
          center - Offset(0, r),
          center + Offset(0, r),
          markPaint,
        );
      } else {
        final inset = bounds.deflate(
          math.min(bounds.width, bounds.height) * .12,
        );
        canvas.drawLine(inset.topLeft, inset.bottomRight, markPaint);
        canvas.drawLine(inset.topRight, inset.bottomLeft, markPaint);
      }
      canvas.restore();
    }
  }

  // ===========================================================================
  // 6. STAIRS
  // ===========================================================================

  static void drawStairs({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    required double zoomScale,
    String? selectedElementId,
    ArchitectProject? project,
    AppLocalizations? l10n,
    ArchitectDimensionScale dimensionScale = ArchitectDimensionScale.scale100,
  }) {
    for (final stair in storey.stairs) {
      drawStair(
        canvas: canvas,
        stair: stair,
        zoomScale: zoomScale,
        storey: storey,
        project: project,
        cutHeight: storey.cutPlaneHeight,
        l10n: l10n,
        dimensionScale: dimensionScale,
        background: palette.background,
        color: stair.id == selectedElementId
            ? const Color(0xFF00E5FF)
            : stair.design?.isDraft == true
            ? const Color(0xFFD32F2F)
            : palette.foreground(const Color(0xFF1B5E20)),
      );
    }
  }

  static void drawStair({
    required Canvas canvas,
    required ArchitectStair stair,
    required double zoomScale,
    Color color = const Color(0xFF1B5E20),
    Color background = Colors.white,
    double? cutHeight,
    ArchitectStorey? storey,
    ArchitectProject? project,
    AppLocalizations? l10n,
    bool labels = true,
    ArchitectDimensionScale dimensionScale = ArchitectDimensionScale.scale100,
  }) => ArchitectStairPlanPainter.draw(
    canvas: canvas,
    stair: stair,
    scale: zoomScale,
    color: color,
    background: background,
    cutHeight: cutHeight,
    storey: storey,
    project: project,
    l10n: l10n,
    labels: labels,
    dimensionScale: dimensionScale,
  );

  // ===========================================================================
  // === SECTION: [SEC-DIMENSIONS] DIMENSIONS ===
  // --- SUBSECTION: [TAG:ARCH_DIMENSION_LABELS] Dimension lines and outward text ---
  // ===========================================================================

  static void drawDimensions({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    ArchitectStorey? dimensionStorey,
    List<StructuralGridAxis> gridAxes = const [],
    required double zoomScale,
    String? selectedElementId,
    Path? wallObstacles,
    ArchitectUnit unit = ArchitectUnit.meters,
    int? decimals,
    ArchitectDimensionScale dimensionScale = ArchitectDimensionScale.scale100,
  }) {
    for (final dim in storey.dimensions) {
      architectDrawingSources(canvas, {dim.id}, 'dimensions');
      final isSelected = dim.id == selectedElementId;
      if (dim.length < 1e-4) continue;
      final scope = ArchitectTextScope.current;
      final paperScale = ArchitectDrawingScale(
        scope?.denominator ?? dimensionScale.denominator,
      );
      final annotationScale = ArchitectDimensionScale.forDenominator(
        paperScale.denominator,
      );
      final dimPaint = Paint()
        ..color = isSelected
            ? const Color(0xFF00E5FF)
            : palette.foreground(const Color(0xFF37474F))
        ..strokeWidth = isSelected
            ? 2 / zoomScale
            : paperScale.paperToModel(.125)
        ..style = PaintingStyle.stroke;
      final witnessPaint = Paint()
        ..color = palette.foreground(const Color(0xFF78909C))
        ..strokeWidth = paperScale.paperToModel(.1)
        ..style = PaintingStyle.stroke;
      final modelTextHeight =
          scope?.height(dim.id, ArchitectAnnotationRole.dimension) ??
          annotationScale.textHeight;
      final textScale =
          modelTextHeight / ArchitectDrawingScale.fontCapRatio / 11.0;

      if (dim.isCurved && dim.arc != null) {
        _drawArcDimension(
          canvas: canvas,
          dim: dim,
          zoomScale: zoomScale,
          isSelected: isSelected,
          palette: palette,
          paperScale: paperScale,
          dimPaint: dimPaint,
          witnessPaint: witnessPaint,
          modelTextHeight: modelTextHeight,
          textScale: textScale,
          unit: unit,
          decimals: decimals,
        );
        continue;
      }

      final u = dim.unitVector;
      final n = dim.normal;
      final points = dim.dimensionPoints;
      if (points.length < 2) continue;

      final tiers = ArchitectDimensionLayout.layoutTiers(
        dimension: dim,
        scale: zoomScale,
        storey: dimensionStorey ?? storey,
        gridAxes: gridAxes,
        dimensionScale: annotationScale,
      );
      if (tiers.isEmpty) continue;

      for (final segment in ArchitectDimensionLayout.witnessSegments(
        dim,
        tiers,
        dimensionScale: annotationScale,
      )) {
        canvas.drawLine(segment.$1, segment.$2, witnessPaint);
      }
      if (isSelected) {
        final draftingScale = math.max(zoomScale, 80.0);
        for (final witness in dim.witnessPoints) {
          canvas.drawCircle(witness, 3 / draftingScale, dimPaint);
        }
      }

      final tickSize = paperScale.paperToModel(.8);
      final tickVec = (u + n) * (tickSize / 1.414);
      final outward = ArchitectDimensionLayout.outwardFor(dim);
      final textAngle = ArchitectDimensionLayout.textAngle(u);
      final textDown = Offset(-math.sin(textAngle), math.cos(textAngle));
      final outwardFollowsTextDown =
          outward.dx * textDown.dx + outward.dy * textDown.dy > 0;
      final lineClearance = paperScale.paperToModel(.4);

      for (final tier in tiers) {
        // Dimension line
        for (final (start, end) in tier.strokes) {
          canvas.drawLine(start, end, dimPaint);
        }

        // Architectural 45-degree ticks
        for (final point in tier.points) {
          canvas.drawLine(point - tickVec, point + tickVec, dimPaint);
        }

        // Dimension text
        for (
          var segmentIndex = 0;
          segmentIndex < tier.segments.length;
          segmentIndex++
        ) {
          final segment = tier.segments[segmentIndex];
          final p1 = segment.$1, p2 = segment.$2;
          final isSingleSegment =
              tier.segments.length == 1 &&
              (dim.style != ArchitectDimensionStyle.exterior ||
                  tier.tierIndex == 2);
          final text =
              isSingleSegment && dim.customText?.trim().isNotEmpty == true
              ? dim.customText!
              : BimDistanceUnit.trimZeros(
                  unit
                      .toUnit((p2 - p1).distance)
                      .toStringAsFixed(
                        decimals ??
                            (unit == ArchitectUnit.centimeters ||
                                    unit == ArchitectUnit.millimeters
                                ? 0
                                : 2),
                      ),
                );

          final tp = ArchitectTextPainter(
            elementId: dim.id,
            role: ArchitectAnnotationRole.dimension,
            modelScale: textScale,
            text: TextSpan(
              text: text,
              style: TextStyle(
                color: isSelected
                    ? const Color(0xFF00E5FF)
                    : palette.foreground(const Color(0xFF263238)),
                fontFamily: 'ArchitectNoto',
                fontSize: 11.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          final textWidth = tp.width * textScale;
          final clearance = paperScale.paperToModel(.6);
          final center = ArchitectDimensionLayout.segmentTextCenter(
            tier: tier,
            segmentIndex: segmentIndex,
            direction: u,
            textWidth: textWidth,
            clearance: clearance,
          );
          final displacement = center - (p1 + p2) / 2;
          if (displacement.distance > 1e-9) {
            final sign = displacement.dx * u.dx + displacement.dy * u.dy < 0
                ? -1.0
                : 1.0;
            canvas.drawLine(
              sign < 0 ? p1 : p2,
              center + u * sign * (textWidth / 2 + clearance / 2),
              dimPaint,
            );
          }
          final labelEdge = center + outward * lineClearance;
          canvas.save();
          canvas.translate(labelEdge.dx, labelEdge.dy);
          canvas.rotate(textAngle);
          canvas.scale(textScale);
          // Anchor the line-facing edge of the complete text box. Rotation
          // can swap that edge, especially on vertical lines and rotated sheets.
          final top = outwardFollowsTextDown ? 0.0 : -tp.height;
          tp.paint(canvas, Offset(-tp.width / 2, top));
          canvas.restore();
        }
      }
    }
  }

  static void _drawArcDimension({
    required Canvas canvas,
    required ArchitectDimension dim,
    required double zoomScale,
    required bool isSelected,
    required ArchitectCanvasPalette palette,
    required ArchitectDrawingScale paperScale,
    required Paint dimPaint,
    required Paint witnessPaint,
    required double modelTextHeight,
    required double textScale,
    required ArchitectUnit unit,
    required int? decimals,
  }) {
    final arc = dim.arc!;
    final r = dim.arcRadius;
    final arcRect = Rect.fromCircle(center: arc.center, radius: r);
    canvas.drawArc(arcRect, arc.startAngle, arc.sweep, false, dimPaint);

    final extensionLen = paperScale.paperToModel(1);
    final tickSize = paperScale.paperToModel(.8);
    for (final ratio in const [0.0, 1.0]) {
      final pt = dim.arcPointAt(ratio);
      final radial = (pt - arc.center) / r;
      final ext = radial * extensionLen;
      canvas.drawLine(pt - ext, pt + ext, witnessPaint);

      final uLocal = arc.tangentAt(ratio);
      final nLocal = Offset(-uLocal.dy, uLocal.dx);
      final tickVec = (uLocal + nLocal) * (tickSize / 1.414);
      canvas.drawLine(pt - tickVec, pt + tickVec, dimPaint);
    }

    if (isSelected) {
      final draftingScale = math.max(zoomScale, 80.0);
      for (final witness in [arc.start, arc.end]) {
        canvas.drawCircle(witness, 3 / draftingScale, dimPaint);
      }
    }

    final text = dim.customText?.trim().isNotEmpty == true
        ? dim.customText!
        : BimDistanceUnit.trimZeros(
            unit
                .toUnit(arc.length)
                .toStringAsFixed(
                  decimals ??
                      (unit == ArchitectUnit.centimeters ||
                              unit == ArchitectUnit.millimeters
                          ? 0
                          : 2),
                ),
          );
    final tp = ArchitectTextPainter(
      elementId: dim.id,
      role: ArchitectAnnotationRole.dimension,
      modelScale: textScale,
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: isSelected
              ? const Color(0xFF00E5FF)
              : palette.foreground(const Color(0xFF263238)),
          fontFamily: 'ArchitectNoto',
          fontSize: 11.0,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final midPt = dim.arcPointAt(0.5);
    final uMid = arc.tangentAt(0.5);
    final radialOut = (midPt - arc.center) / r;
    final sideNormal = r >= arc.radius - 1e-6 ? radialOut : -radialOut;
    final lines = tp.computeLineMetrics();
    final multiline = lines.length > 1;
    final halfHeight = multiline
        ? tp.height * textScale / 2
        : modelTextHeight / 2;
    final mid = midPt + sideNormal * (halfHeight + paperScale.paperToModel(.4));
    canvas.save();
    canvas.translate(mid.dx, mid.dy);
    canvas.rotate(ArchitectDimensionLayout.textAngle(uMid));
    canvas.scale(textScale);
    final top = multiline || lines.isEmpty
        ? -tp.height / 2
        : -lines.first.baseline + modelTextHeight / textScale / 2;
    tp.paint(canvas, Offset(-tp.width / 2, top));
    canvas.restore();
  }

  // ===========================================================================
  // === SECTION: [SEC-ANNOTATIONS] ELEVATION MARKERS & ANNOTATIONS ===
  // --- SUBSECTION: [TAG:ARCH_ELEMENT_LABELS] Level markers and drafted text ---
  // ===========================================================================

  static T _withLevelScope<T>(
    ArchitectProject? project,
    double renderScale,
    T Function() body,
  ) {
    if (ArchitectTextScope.current != null || project == null) return body();
    final id = project.activeStoreyId;
    final key = id.startsWith('view:')
        ? project.document.viewScales.keys
                  .where((k) => k.endsWith(':${id.substring(5)}'))
                  .firstOrNull ??
              'elevation:${id.substring(5)}'
        : 'plan:$id';
    return ArchitectTextScope(
      project.document,
      key,
      project.document.annotationScaleFor(key, project.dimensionScale.denominator),
      renderScale <= 0 ? 1.0 : renderScale,
      levelUnits: project.levelUnits,
      levelDecimals: project.levelDecimals,
    ).run(body);
  }

  static ArchitectLevelSymbol _resolvedLevelSymbol(
    ArchitectElevationMarker marker,
    ArchitectStorey storey,
    ArchitectTextScope? scope,
  ) {
    if (marker.symbol != ArchitectLevelSymbol.automatic) {
      return marker.symbol;
    }
    final isSectionOrElevation =
        scope?.view.startsWith('section:') == true ||
        scope?.view.startsWith('elevation:') == true ||
        storey.id.startsWith('view:');
    return isSectionOrElevation
        ? ArchitectLevelSymbol.elevation
        : ArchitectLevelSymbol.plan;
  }

  static ({
    ArchitectLevelSymbol symbol,
    double s,
    double viewRot,
    Offset textOffset,
    ArchitectTextPainter textPainter,
    ({ArchitectTextPainter painter, Offset offset})? absoluteText,
    double textModelW,
    double textModelH,
    Rect symbolLocalRect,
    Rect textLocalRect,
    List<Rect> symbolHitRects,
  }) _levelMarkerLayout({
    required ArchitectElevationMarker marker,
    required ArchitectStorey storey,
    required double zoomScale,
    ArchitectProject? project,
    Color color = const Color(0xFF212121),
  }) {
    final safeZoom = zoomScale <= 0 ? 1.0 : zoomScale;
    final scope = ArchitectTextScope.current;
    final paper = ArchitectDrawingScale(scope?.denominator ?? 100);
    final compact = scope?.publication == true && storey.isSite;
    final s = paper.paperToModel(compact ? .85 : 1.5);
    final symbol = _resolvedLevelSymbol(marker, storey, scope);
    final viewRot = scope?.viewRotationRad ?? 0.0;
    final view = scope?.view;
    final isPlanStorey = !storey.isSite && !storey.id.startsWith('view:');
    final isFloorPlan = ArchitectPlanLevel.isFloorPlan(storey, view);
    // Render and measure against the model even when the drawing only paints
    // selected elements or the slab layer is hidden.
    final floor = isFloorPlan && marker.leaderAnchor == null
        ? project?.storeys.where((s) => s.id == storey.id).firstOrNull
        : null;
    final elevation = floor == null
        ? marker.elevation
        : ArchitectPlanLevel.elevationAt(project!, marker.position, floor: floor);
    final formatted =
        scope?.level(
          elevation,
          units: marker.units,
          decimals: marker.decimals,
        ) ??
        formatArchitectLevel(
          elevation,
          units: marker.units ?? project?.levelUnits ?? ArchitectUnit.meters,
          decimals: marker.decimals ?? project?.levelDecimals ?? 2,
        );
    final suffix = marker.label?.trim();
    final displayText = suffix != null && suffix.isNotEmpty
        ? '$formatted ($suffix)'
        : formatted;
    ArchitectTextPainter label(String text, FontWeight weight) =>
        ArchitectTextPainter(
          elementId: marker.id,
          role: ArchitectAnnotationRole.projectLevel,
          modelScale: 1 / safeZoom,
          text: TextSpan(
            text: text,
            style: TextStyle(
              color: color,
              fontFamily: 'ArchitectNoto',
              fontSize: 12.0,
              fontWeight: weight,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    final tp = label(displayText, compact ? FontWeight.normal : FontWeight.bold);
    final isPlan = isFloorPlan ||
        (isPlanStorey && view?.startsWith('ceiling:') == true);
    final isFacade = view?.startsWith('elevation:') == true;
    final datum = isPlan || (isFacade && marker.showsAbsoluteOnFacade)
        ? project?.absoluteLevelDatum
        : null;
    ArchitectTextPainter? absolutePainter;
    if (project != null && datum != null) {
      final units = marker.units ?? scope?.levelUnits ?? project.levelUnits;
      final decimals = marker.decimals ?? scope?.levelDecimals ?? project.levelDecimals;
      absolutePainter = label(
        units.toUnit(datum + elevation).toStringAsFixed(decimals.clamp(0, 4)),
        FontWeight.normal,
      );
    }
    final textModelW = tp.width / safeZoom;
    final textModelH = tp.height / safeZoom;
    final isPointSymbol = ArchitectLevelSymbolGeometry.isPoint(symbol);
    // Place the elevation text close to the symbol body while clearing strokes.
    final textOffset = isPointSymbol
        ? Offset(s * 1.32, -s * 0.15)
        : symbol.hasVerticalLine
        ? Offset(s * .55, -s * 1.45)
        : Offset(s * 1.05, -s * 0.20);
    var textLocalRect = Rect.fromLTWH(
      textOffset.dx,
      textOffset.dy - textModelH,
      textModelW,
      textModelH,
    );
    final absoluteOffset = Offset(
      textOffset.dx,
      (isFacade && symbol.hasVerticalLine
          ? s * ArchitectLevelSymbolGeometry.verticalShelf
          : 0) + paper.paperToModel(.35),
    );
    if (absolutePainter != null) {
      textLocalRect = textLocalRect.expandToInclude(Rect.fromLTWH(
        absoluteOffset.dx,
        absoluteOffset.dy,
        absolutePainter.width / safeZoom,
        absolutePainter.height / safeZoom,
      ));
    }
    final symbolLocalRect = ArchitectLevelSymbolGeometry.bounds(
      symbol,
      s,
      math.max(s * 3.6, textLocalRect.right + s * 0.25),
    );
    final symbolHitRects = symbol.hasVerticalLine
        ? [
            Rect.fromLTRB(
              -s,
              s * ArchitectLevelSymbolGeometry.verticalShelf,
              symbolLocalRect.right,
              0,
            ),
            Rect.fromLTRB(-s * .12, symbolLocalRect.top, s * .12, 0),
          ]
        : [symbolLocalRect];
    return (
      symbol: symbol,
      s: s,
      viewRot: viewRot,
      textOffset: textOffset,
      textPainter: tp,
      absoluteText: absolutePainter == null
          ? null
          : (painter: absolutePainter, offset: absoluteOffset),
      textModelW: textModelW,
      textModelH: textModelH,
      symbolLocalRect: symbolLocalRect,
      textLocalRect: textLocalRect,
      symbolHitRects: symbolHitRects,
    );
  }

  static Offset _levelLocalToWorld(Offset origin, Offset local, double viewRot) {
    if (viewRot.abs() <= 1e-6) return origin + local;
    final c = math.cos(-viewRot);
    final sn = math.sin(-viewRot);
    return origin + Offset(local.dx * c - local.dy * sn, local.dx * sn + local.dy * c);
  }

  static Offset _levelWorldToLocal(Offset origin, Offset world, double viewRot) {
    final d = world - origin;
    if (viewRot.abs() <= 1e-6) return d;
    final c = math.cos(viewRot);
    final sn = math.sin(viewRot);
    return Offset(d.dx * c - d.dy * sn, d.dx * sn + d.dy * c);
  }

  /// World-space bounding box of [marker], covering both its symbol and label.
  static Rect elevationMarkerBounds(
    ArchitectElevationMarker marker, {
    required ArchitectStorey storey,
    ArchitectProject? project,
    double zoomScale = 1.0,
  }) => _withLevelScope(project, zoomScale, () {
    final layout = _levelMarkerLayout(
      marker: marker,
      storey: storey,
      zoomScale: zoomScale,
      project: project,
    );
    final local = layout.symbolLocalRect.expandToInclude(layout.textLocalRect);
    final pts = [
      _levelLocalToWorld(marker.position, local.topLeft, layout.viewRot),
      _levelLocalToWorld(marker.position, local.topRight, layout.viewRot),
      _levelLocalToWorld(marker.position, local.bottomRight, layout.viewRot),
      _levelLocalToWorld(marker.position, local.bottomLeft, layout.viewRot),
    ];
    final bounds = Rect.fromLTRB(
      pts.map((p) => p.dx).reduce(math.min),
      pts.map((p) => p.dy).reduce(math.min),
      pts.map((p) => p.dx).reduce(math.max),
      pts.map((p) => p.dy).reduce(math.max),
    );
    final anchor = marker.leaderAnchor;
    return anchor == null ? bounds : bounds.expandToInclude(anchor & Size.zero);
  });

  /// Pickable/selection outline of [marker] covering its symbol and text label.
  static Path elevationMarkerOutline(
    ArchitectElevationMarker marker, {
    required ArchitectStorey storey,
    ArchitectProject? project,
    double renderScale = 1.0,
  }) => _withLevelScope(project, renderScale, () {
    final layout = _levelMarkerLayout(
      marker: marker,
      storey: storey,
      zoomScale: renderScale,
      project: project,
    );
    final outline = Path();
    final regions = [...layout.symbolHitRects, layout.textLocalRect];
    for (final region in regions) {
      final local = region.inflate(.015);
      outline.addPolygon([
        _levelLocalToWorld(marker.position, local.topLeft, layout.viewRot),
        _levelLocalToWorld(marker.position, local.topRight, layout.viewRot),
        _levelLocalToWorld(marker.position, local.bottomRight, layout.viewRot),
        _levelLocalToWorld(marker.position, local.bottomLeft, layout.viewRot),
      ], true);
    }
    return outline;
  });

  /// Returns whether [point] hits either the symbol geometry or text label of [marker].
  static bool hitTestElevationMarker(
    ArchitectElevationMarker marker,
    Offset point, {
    required ArchitectStorey storey,
    ArchitectProject? project,
    double tolerance = 0.0,
    double renderScale = 1.0,
  }) => _withLevelScope(project, renderScale, () {
    final layout = _levelMarkerLayout(
      marker: marker,
      storey: storey,
      zoomScale: renderScale,
      project: project,
    );
    final local = _levelWorldToLocal(marker.position, point, layout.viewRot);
    return layout.symbolHitRects.any((rect) => rect.inflate(tolerance).contains(local)) ||
        layout.textLocalRect.inflate(tolerance).contains(local);
  });

  static void drawElevationMarkers({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    required double zoomScale,
    ArchitectProject? project,
    String? selectedElementId,
  }) {
    final safeZoom = zoomScale <= 0 ? 1.0 : zoomScale;
    for (final marker in storey.elevationMarkers) {
      architectDrawingSources(canvas, {marker.id}, 'elevationMarkers');
      final isSelected = marker.id == selectedElementId;
      final p = marker.position;
      final color = isSelected
          ? const Color(0xFF00E5FF)
          : palette.foreground(const Color(0xFF212121));
      final markerPaint = Paint()
        ..color = color
        ..strokeWidth = 1.0 / safeZoom
        ..style = PaintingStyle.stroke;
      if (marker.leaderAnchor case final anchor? when anchor != p) {
        architectDrawStyledPath(
          canvas,
          Path()..moveTo(anchor.dx, anchor.dy)..lineTo(p.dx, p.dy),
          Paint()
            ..color = color
            ..strokeWidth = .85 / safeZoom
            ..style = PaintingStyle.stroke,
          lineType: 'DASHED',
          dashPattern: [9 / safeZoom, 5 / safeZoom],
        );
      }
      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      final layout = _levelMarkerLayout(
        marker: marker,
        storey: storey,
        zoomScale: safeZoom,
        project: project,
        color: color,
      );
      final s = layout.s;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      if (layout.viewRot.abs() > 1e-6) canvas.rotate(-layout.viewRot);
      ArchitectLevelSymbolGeometry.paint(
        canvas,
        symbol: layout.symbol,
        s: s,
        shelfEnd: layout.symbolLocalRect.right,
        stroke: markerPaint,
        fill: fillPaint,
      );

      canvas.save();
      canvas.translate(layout.textOffset.dx, layout.textOffset.dy);
      canvas.scale(1.0 / safeZoom);
      layout.textPainter.paint(canvas, Offset(0, -layout.textPainter.height));
      canvas.restore();
      if (layout.absoluteText case final absolute?) {
        canvas.save();
        canvas.translate(absolute.offset.dx, absolute.offset.dy);
        canvas.scale(1.0 / safeZoom);
        absolute.painter.paint(canvas, Offset.zero);
        canvas.restore();
      }
      canvas.restore();
    }
  }

  static void _drawEndCap({
    required Canvas canvas,
    required Offset point,
    required Offset direction,
    required ArchitectLineEndCap cap,
    required double size,
    required Paint paint,
  }) {
    if (cap == ArchitectLineEndCap.none || size <= 0) return;
    final perp = Offset(-direction.dy, direction.dx);
    switch (cap) {
      case ArchitectLineEndCap.arrowFilled:
        final p1 = point;
        final p2 = point - direction * size + perp * (size * 0.35);
        final p3 = point - direction * size - perp * (size * 0.35);
        final arrowPath = Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy)
          ..close();
        canvas.drawPath(
          arrowPath,
          Paint()
            ..color = paint.color
            ..style = PaintingStyle.fill,
        );
        break;
      case ArchitectLineEndCap.arrowOpen:
        final p1 = point;
        final p2 = point - direction * size + perp * (size * 0.4);
        final p3 = point - direction * size - perp * (size * 0.4);
        canvas.drawLine(p1, p2, paint);
        canvas.drawLine(p1, p3, paint);
        break;
      case ArchitectLineEndCap.dotFilled:
        canvas.drawCircle(
          point,
          size * 0.35,
          Paint()
            ..color = paint.color
            ..style = PaintingStyle.fill,
        );
        break;
      case ArchitectLineEndCap.dotOpen:
        canvas.drawCircle(point, size * 0.35, paint);
        break;
      case ArchitectLineEndCap.tick:
        final tickDir = (direction + perp) / math.sqrt(2);
        canvas.drawLine(
          point - tickDir * (size * 0.6),
          point + tickDir * (size * 0.6),
          paint,
        );
        break;
      case ArchitectLineEndCap.none:
        break;
    }
  }

  static Path _buildPolylinePath(ArchitectCadPrimitive prim) {
    final path = Path();
    final pts = prim.linePoints;
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);

    final bulges = prim.bulges;
    for (var i = 0; i < pts.length - 1; i++) {
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final b = (bulges != null && i < bulges.length) ? bulges[i] : 0.0;
      if (b.abs() > 1e-6) {
        final arc = ArchitectWallArc(p1, p2, b);
        final arcPts = arc.face(0, 0);
        for (var j = 1; j < arcPts.length; j++) {
          path.lineTo(arcPts[j].dx, arcPts[j].dy);
        }
      } else {
        path.lineTo(p2.dx, p2.dy);
      }
    }
    if (prim.closed == true) {
      path.close();
    }
    return path;
  }

  static void drawAnnotations({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    required double zoomScale,
    String? selectedElementId,
  }) {
    for (final ann in storey.annotations) {
      architectDrawingSources(canvas, {
        ann.id,
      }, ann.hasLeader ? 'leaderNote' : 'annotations');
      final isSelected = ann.id == selectedElementId;
      final textPaintColor = isSelected
          ? const Color(0xFF00E5FF)
          : palette.foreground(Color(ann.colorValue));

      final geom = ArchitectAnnotationLayout.leaderGeometry(ann);
      if (geom != null) {
        final arrowPt = geom.arrowPoint;
        final landingPt = geom.landingPoint;
        final attachPt = geom.attachPoint;
        final leaderVec = landingPt - arrowPt;
        final dirVec = leaderVec.distance > 1e-4
            ? leaderVec
            : (attachPt - arrowPt);
        final unitDir = dirVec.distance > 1e-4
            ? dirVec / dirVec.distance
            : const Offset(1, 0);

        final leaderPaint = Paint()
          ..color = textPaintColor
          ..strokeWidth = (isSelected ? 2.0 : 1.2) / zoomScale
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;

        // Leader line and connected horizontal shoulder
        canvas.drawLine(arrowPt, landingPt, leaderPaint);
        canvas.drawLine(landingPt, attachPt, leaderPaint);

        // Solid arrowhead / dot at arrowPt (clamp ensures visibility on screen)
        final arrowSize = math.max(ann.leaderArrowSize * 4.0, 9.0) / zoomScale;
        _drawEndCap(
          canvas: canvas,
          point: arrowPt,
          direction: -unitDir,
          cap: ann.leaderArrowStyle,
          size: arrowSize,
          paint: leaderPaint,
        );
      }

      final tp = ArchitectAnnotationLayout.painter(ann, color: textPaintColor);
      canvas.save();
      canvas.translate(ann.position.dx, ann.position.dy);
      canvas.rotate(ann.rotationDeg * math.pi / 180);
      if (ann.bordered) {
        final fontHeight = ArchitectTextScope.current?.height(
          ann.id,
          ArchitectAnnotationLayout.roleFor(ann),
        );
        final borderRect = ArchitectAnnotationLayout.boxRect(
          ann,
          tp.size,
          fontHeight: fontHeight,
        );
        final borderPaint = Paint()
          ..color = textPaintColor
          ..strokeWidth = (isSelected ? 2.0 : 1.2) / zoomScale
          ..style = PaintingStyle.stroke;
        canvas.drawRect(borderRect, borderPaint);
      }
      tp.paint(canvas, Offset.zero);
      canvas.restore();
    }
  }

  // ===========================================================================
  // 9. CAD PRIMITIVES
  // ===========================================================================

  static void drawCadPrimitives({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    required double zoomScale,
    ArchitectDimensionScale dimensionScale = ArchitectDimensionScale.scale100,
    String? selectedElementId,
    bool? hatchesOnly,
    bool hatchSelectionOnly = false,
  }) {
    final unitsPerMm = ArchitectDrawingScale(
      ArchitectTextScope.current?.denominator ?? dimensionScale.denominator,
    ).paperToModel(1);
    final patternUnits = ArchitectLinePresentation.patternUnits(
      zoomScale,
      unitsPerMm,
      canvas: canvas,
    );
    final visible = ArchitectLinePresentation.paper(canvas)
        ? null
        : canvas.getLocalClipBounds().inflate(4 / zoomScale);
    for (final prim in storey.cadPrimitives) {
      if (hatchesOnly != null &&
          (prim.type == CadPrimitiveType.hatch) != hatchesOnly) {
        continue;
      }
      architectDrawingSources(canvas, {prim.id}, 'cadPrimitives');
      final isSelected = prim.id == selectedElementId;
      final paint = Paint()
        ..color = isSelected
            ? const Color(0xFF00E5FF)
            : palette.foreground(Color(prim.colorValue))
        ..strokeWidth = (isSelected ? 2.4 : prim.strokeWidth) / zoomScale
        ..style = PaintingStyle.stroke;

      if (prim.type == CadPrimitiveType.mask) {
        final boundary = ArchitectContour.path(
          prim.polygonCorners,
          prim.holes,
          bulges: prim.bulges,
        );
        if (!hatchSelectionOnly) {
          architectDrawKnockout(canvas, boundary, palette.background);
          if (prim.maskBorder == true) {
            _drawCadStyledPath(
              canvas: canvas,
              path: boundary,
              style: prim.lineStyle,
              patternUnits: patternUnits,
              visible: visible,
              paint: Paint()
                ..color = palette.foreground(const Color(0xFF20252A))
                ..style = PaintingStyle.stroke
                ..strokeWidth = ArchitectLinePresentation.stroke(
                    zoomScale, .18, pixels: 1, canvas: canvas,
                    denominator: dimensionScale.denominator,
                  ),
            );
          }
        }
        if (isSelected) {
          canvas.drawPath(
            boundary,
            Paint()
              ..color = const Color(0xFF00E5FF)
              ..strokeWidth = 2.0 / zoomScale
              ..style = PaintingStyle.stroke,
          );
        }
      } else if (prim.type == CadPrimitiveType.hatch) {
        final boundary = ArchitectContour.path(
          prim.polygonCorners,
          prim.holes,
          bulges: prim.bulges,
        );
        final color = Color(prim.colorValue);
        // Keep fill interiors below walls and draw only an outline in the
        // selection layer, without compounding their transparency.
        if (!hatchSelectionOnly) {
          canvas.save();
          canvas.clipPath(boundary);
          if (prim.hatchPattern.isSolid) {
            architectDrawingSources(canvas, {prim.id}, 'cadFill');
            canvas.drawPath(
              boundary,
              Paint()
                ..color = color
                ..style = PaintingStyle.fill,
            );
          } else {
            canvas.drawPath(
              ArchitectHatchGeometry.path(
                boundary: boundary,
                pattern: prim.hatchPattern,
                unitsPerMm: unitsPerMm,
                scale: prim.hatchScale,
                angleDeg: prim.hatchAngle,
                visibleBounds: canvas.getLocalClipBounds(),
                origin: prim.polygonCorners.first,
              ),
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = ArchitectLinePresentation.stroke(
                  zoomScale,
                  .13,
                  pixels: .8,
                  canvas: canvas,
                  denominator: dimensionScale.denominator,
                ),
            );
          }
          canvas.restore();
        }
        architectDrawingSources(canvas, {prim.id}, 'cadPrimitives');
        if (prim.hatchBorder || isSelected) {
          final borderColor = isSelected
              ? paint.color
              : prim.hatchPattern.isSolid
              ? palette.foreground(ArchitectPaperStyle.rule)
              : color;
          final borderPaint = Paint()
            ..color = borderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected
                ? paint.strokeWidth
                : ArchitectLinePresentation.stroke(
                    zoomScale,
                    .18,
                    pixels: 1,
                    canvas: canvas,
                    denominator: dimensionScale.denominator,
                  );
          if (prim.hatchBorder) {
            _drawCadStyledPath(
              canvas: canvas,
              path: boundary,
              style: prim.lineStyle,
              patternUnits: patternUnits,
              visible: visible,
              paint: borderPaint,
            );
          } else {
            canvas.drawPath(boundary, borderPaint);
          }
        }
      } else if (prim.type == CadPrimitiveType.line) {
        if (prim.isCurved && prim.arc != null) {
          final arc = prim.arc!;
          final pts = arc.face(0, 0);
          if (pts.isNotEmpty) {
            final arcPath = Path()..addPolygon(pts, false);
            _drawCadStyledPath(
              canvas: canvas,
              path: arcPath,
              style: prim.lineStyle,
              patternUnits: patternUnits,
              visible: visible,
              paint: paint,
            );
          }
          final capSz = (prim.capSize * 2.0) / zoomScale;
          if (prim.startCap != ArchitectLineEndCap.none) {
            _drawEndCap(
              canvas: canvas,
              point: prim.startPoint,
              direction: arc.tangentAt(0),
              cap: prim.startCap,
              size: capSz,
              paint: paint,
            );
          }
          if (prim.endCap != ArchitectLineEndCap.none) {
            _drawEndCap(
              canvas: canvas,
              point: prim.endPoint,
              direction: -arc.tangentAt(1),
              cap: prim.endCap,
              size: capSz,
              paint: paint,
            );
          }
        } else {
          _drawCadStyledPath(
            canvas: canvas,
            path: Path()..addPolygon(prim.linePoints, false),
            style: prim.lineStyle,
            patternUnits: patternUnits,
            visible: visible,
            paint: paint,
          );
          final lineVec = prim.endPoint - prim.startPoint;
          final lineLen = lineVec.distance;
          if (lineLen > 1e-4) {
            final u = lineVec / lineLen;
            final capSz = (prim.capSize * 2.0) / zoomScale;
            if (prim.startCap != ArchitectLineEndCap.none) {
              _drawEndCap(
                canvas: canvas,
                point: prim.startPoint,
                direction: -u,
                cap: prim.startCap,
                size: capSz,
                paint: paint,
              );
            }
            if (prim.endCap != ArchitectLineEndCap.none) {
              _drawEndCap(
                canvas: canvas,
                point: prim.endPoint,
                direction: u,
                cap: prim.endCap,
                size: capSz,
                paint: paint,
              );
            }
          }
        }
      } else if (prim.type == CadPrimitiveType.polyline) {
        final polyPath = _buildPolylinePath(prim);
        final polyPaint = (prim.customWidth != null && prim.customWidth! > 0)
            ? (Paint()
                ..color = paint.color
                ..strokeWidth = (isSelected
                    ? 2.4
                    : (prim.customWidth! * unitsPerMm))
                ..style = PaintingStyle.stroke)
            : paint;
        _drawCadStyledPath(
          canvas: canvas,
          path: polyPath,
          style: prim.lineStyle,
          patternUnits: patternUnits,
          visible: visible,
          paint: polyPaint,
        );
      } else if (prim.type == CadPrimitiveType.arc) {
        final arc = prim.arc;
        if (arc != null && arc.chordLength > 1e-4) {
          final pts = arc.face(0, 0);
          if (pts.isNotEmpty) {
            final arcPath = Path()..addPolygon(pts, false);
            _drawCadStyledPath(
              canvas: canvas,
              path: arcPath,
              style: prim.lineStyle,
              patternUnits: patternUnits,
              visible: visible,
              paint: paint,
            );
          }
        }
      } else if (prim.type == CadPrimitiveType.spline) {
        final splinePath = ArchitectSplineGeometry.generatePath(
          prim.linePoints,
          closed: prim.closed == true,
        );
        _drawCadStyledPath(
          canvas: canvas,
          path: splinePath,
          style: prim.lineStyle,
          patternUnits: patternUnits,
          visible: visible,
          paint: paint,
        );
      } else if (prim.type == CadPrimitiveType.ellipse) {
        final ellipse = ArchitectEllipseGeometry.fromPrimitive(prim);
        if (ellipse.isValid) {
          _drawCadStyledPath(
            canvas: canvas,
            path: ellipse.path,
            style: prim.lineStyle,
            patternUnits: patternUnits,
            visible: visible,
            paint: paint,
          );
        }
      } else if (prim.type == CadPrimitiveType.rect) {
        _drawCadStyledPath(
          canvas: canvas,
          path: ArchitectContour.path(prim.polygonCorners, prim.holes),
          style: prim.lineStyle,
          patternUnits: patternUnits,
          visible: visible,
          paint: paint,
        );
      } else if (prim.type == CadPrimitiveType.circle) {
        final r = (prim.endPoint - prim.startPoint).distance;
        canvas.drawCircle(prim.startPoint, r, paint);
      }
    }
  }

  static void _drawCadStyledPath({
    required Canvas canvas,
    required Path path,
    required ArchitectLineStyle style,
    required double patternUnits,
    required Rect? visible,
    required Paint paint,
  }) {
    if (canvas is ArchitectVectorCanvas &&
        !style.isSolid &&
        style.symbol == null) {
      final lineType = switch (style.id) {
        'dashed' => 'DASHED',
        'shortDashed' => 'HIDDEN',
        'longDashed' => 'DASHED2',
        'dotted' => 'DOTTED',
        'sparseDotted' => 'DOTTED2',
        'dashDot' => 'DASHDOT',
        'dashDoubleDot' => 'DIVIDE',
        'longDashDot' => 'CENTER',
        'longShortDash' => 'PHANTOM',
        'doubleDashDot' => 'DASHDOT2',
        _ => 'DASHED',
      };
      canvas.drawStyledPath(
        path,
        paint,
        lineType: lineType,
        dashPattern: [for (final v in style.segmentsMm) v * patternUnits],
      );
      return;
    }
    canvas.drawPath(
      ArchitectLinePattern.path(
        path,
        style,
        patternUnits,
        visibleBounds: visible,
      ),
      paint,
    );
  }

  // ===========================================================================
  // 9B. ARCHITECTURAL 3D/2D COMPONENTS (FURNITURE, SANITARY, KITCHEN)
  // ===========================================================================

  static void drawComponents({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectStorey storey,
    ArchitectProject? project,
    required double zoomScale,
    String? selectedElementId,
    Set<String> selectedElementIds = const {},
    bool layerVisible = true,
    bool onlyServiceComponents = false,
  }) {
    final ownedIds = project == null
        ? const <String>{}
        : {
            for (final floor in project.storeys.where((s) => s.id == storey.id))
              for (final c in floor.components) c.id,
          };
    final components = project == null
        ? storey.components
        : [
            if (!onlyServiceComponents)
              ...storey.components.where((c) => !c.isServiceComponent),
            ...ArchitectServiceGeometry.componentsOnLevel(
              project,
              storey,
            ).where(
              (c) =>
                  !ownedIds.contains(c.id) ||
                  storey.components.any((own) => own.id == c.id),
            ),
          ];
    for (final comp in components) {
      if (!comp.isVisible ||
          (!layerVisible && !comp.isServiceComponent) ||
          (onlyServiceComponents && !comp.isServiceComponent)) {
        continue;
      }
      final paramKeys = comp.parameters.keys.toList()..sort();
      final paramSig = [
        for (final k in paramKeys) '$k=${comp.parameters[k]}',
      ].join(',');
      architectDrawingSources(
        canvas,
        {comp.id},
        'components',
        blockTag:
            'comp:${comp.definitionId}:${comp.rotation.toStringAsFixed(3)}:$paramSig',
      );
      final def = ComponentLibraryService.instance.findDefinition(
        comp.definitionId,
      );
      if (def == null) continue;
      final geo = ComponentGeometryCache.instance.getOrCompute(
        def,
        comp.parameters,
      );
      final isSelected =
          comp.id == selectedElementId || selectedElementIds.contains(comp.id);

      canvas.save();
      canvas.translate(comp.position.dx, comp.position.dy);
      canvas.rotate(comp.rotation);

      if (comp.isServiceComponent) {
        architectDrawKnockout(
          canvas,
          geo.block2d.boundsMask,
          ArchitectLinePresentation.paper(canvas)
              ? Colors.white
              : palette.background,
        );
      }

      // 2. Outer outline
      final outlinePaint = Paint()
        ..color = isSelected
            ? const Color(0xFF00E5FF)
            : palette.foreground(const Color(0xFF263238))
        ..strokeWidth = (isSelected ? 2.5 : 1.2) / zoomScale
        ..style = PaintingStyle.stroke;
      canvas.drawPath(geo.block2d.outline, outlinePaint);

      // 3. Inner detail linework
      final detailPaint = Paint()
        ..color = isSelected
            ? const Color(0xFF00E5FF)
            : palette.foreground(const Color(0xFF546E7A))
        ..strokeWidth = (isSelected ? 1.8 : 0.8) / zoomScale
        ..style = PaintingStyle.stroke;
      for (final p in geo.block2d.detailPaths) {
        canvas.drawPath(p, detailPaint);
      }
      ArchitectComponentOpeningPainter.draw(canvas, geo.block2d, detailPaint);

      // If selected, display insertion origin indicator
      if (isSelected) {
        final originDot = Paint()
          ..color = const Color(0xFF00E5FF)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset.zero, 4.0 / zoomScale, originDot);
      }

      canvas.restore();
    }
  }

  // ===========================================================================
  // 10. ACTIVE DRAFTING PREVIEW FOR NEW TOOLS
  // ===========================================================================

  static void drawActiveElementsDrafting({
    required Canvas canvas,
    required ArchitectTool activeTool,
    OpeningType openingType = OpeningType.shaft,
    required Offset? draftStart,
    required Offset? draftEnd,
    required double zoomScale,
    ArchitectUnit unit = ArchitectUnit.meters,
    int? decimals,
    ArchitectLineStyle lineStyle = ArchitectLineStyle.solid,
    ArchitectDimensionScale dimensionScale = ArchitectDimensionScale.scale100,
    ArchitectStair? stairPreview,
    ArchitectStorey? stairStorey,
    ArchitectProject? stairProject,
  }) {
    if (draftStart == null || draftEnd == null) return;
    final p1 = draftStart;
    final p2 = draftEnd;

    final previewPaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..strokeWidth = 1.8 / zoomScale
      ..style = PaintingStyle.stroke;

    final fillPreview = Paint()
      ..color = const Color(0x3300E5FF)
      ..style = PaintingStyle.fill;

    if (activeTool == ArchitectTool.column) {
      final r = 0.15;
      canvas.drawCircle(p2, r, fillPreview);
      canvas.drawCircle(p2, r, previewPaint);
    } else if (activeTool == ArchitectTool.beam) {
      canvas.drawLine(p1, p2, previewPaint);
    } else if (activeTool == ArchitectTool.opening ||
        activeTool == ArchitectTool.cadRect) {
      final rect = Rect.fromPoints(p1, p2);
      if (activeTool == ArchitectTool.opening) {
        if (openingType == OpeningType.circular) {
          final radius = math.min(rect.width, rect.height) / 2;
          canvas.drawCircle(rect.center, radius, fillPreview);
          canvas.drawCircle(rect.center, radius, previewPaint);
        } else {
          canvas.drawRect(rect, fillPreview);
          canvas.drawRect(rect, previewPaint);
        }
      } else {
        canvas.drawPath(
          ArchitectLinePattern.path(
            Path()..addRect(rect),
            lineStyle,
            ArchitectLinePresentation.patternUnits(
              zoomScale,
              ArchitectDrawingScale(dimensionScale.denominator).paperToModel(1),
              canvas: canvas,
            ),
            visibleBounds: ArchitectLinePresentation.paper(canvas)
                ? null
                : canvas.getLocalClipBounds(),
          ),
          previewPaint,
        );
      }
      ArchitectPolygonPainter.draw(
        canvas: canvas,
        polygon: [
          rect.topLeft,
          rect.topRight,
          rect.bottomRight,
          rect.bottomLeft,
        ],
        scale: zoomScale,
        unit: unit,
        decimals: decimals,
      );
      if (activeTool == ArchitectTool.opening) {
        canvas.drawLine(rect.topLeft, rect.bottomRight, previewPaint);
        canvas.drawLine(rect.topRight, rect.bottomLeft, previewPaint);
      }
    } else if (activeTool == ArchitectTool.stair) {
      if (stairPreview != null) {
        drawStair(
          canvas: canvas,
          stair: stairPreview,
          storey: stairStorey,
          project: stairProject,
          cutHeight: stairStorey?.cutPlaneHeight,
          labels: false,
          zoomScale: zoomScale,
          color: const Color(0xFF00897B),
        );
        // Keep the actual snapped insertion corner visible while aiming.
        final anchor = stairPreview.placementCorner;
        final first = stairPreview.plan.nosings.first;
        canvas.drawLine(
          first.$1,
          first.$2,
          previewPaint..strokeWidth = 2 / zoomScale,
        );
        canvas.drawCircle(
          anchor,
          4 / zoomScale,
          Paint()..color = const Color(0xFF00897B),
        );
      }
    } else if (activeTool == ArchitectTool.dimension) {
      canvas.drawLine(p1, p2, previewPaint);
    } else if (activeTool == ArchitectTool.cadLine) {
      canvas.drawPath(
        ArchitectLinePattern.path(
          Path()
            ..moveTo(p1.dx, p1.dy)
            ..lineTo(p2.dx, p2.dy),
          lineStyle,
          ArchitectLinePresentation.patternUnits(
            zoomScale,
            ArchitectDrawingScale(dimensionScale.denominator).paperToModel(1),
            canvas: canvas,
          ),
          visibleBounds: ArchitectLinePresentation.paper(canvas)
              ? null
              : canvas.getLocalClipBounds(),
        ),
        previewPaint,
      );
      final delta = p2 - p1;
      if (delta.distance >= .001) {
        final u = delta / delta.distance;
        ArchitectPolygonPainter.dimension(
          canvas,
          p1,
          p2,
          Offset(-u.dy, u.dx),
          zoomScale,
          unit,
          decimals: decimals,
        );
      }
    } else if (activeTool == ArchitectTool.section ||
        activeTool == ArchitectTool.elevation) {
      canvas.drawLine(p1, p2, previewPaint..strokeWidth = 2.0 / zoomScale);
      canvas.drawCircle(
        p1,
        4 / zoomScale,
        previewPaint..style = PaintingStyle.fill,
      );
      canvas.drawCircle(p2, 4 / zoomScale, previewPaint);
    } else if (activeTool == ArchitectTool.cadCircle) {
      final r = (p2 - p1).distance;
      canvas.drawCircle(p1, r, previewPaint);
      if (r > .001) {
        canvas.drawLine(p1, p2, previewPaint);
        final u = (p2 - p1) / r;
        ArchitectPolygonPainter.dimension(
          canvas,
          p1,
          p2,
          Offset(-u.dy, u.dx),
          zoomScale,
          unit,
          decimals: decimals,
        );
      }
    } else if (activeTool == ArchitectTool.measure) {
      canvas.drawLine(p1, p2, previewPaint);
      // Endpoint markers only; the single live dimension renders parallel at the leading pointer.
      final delta = p2 - p1;
      if (delta.distance > 1e-4) {
        final dotPaint = Paint()
          ..color = const Color(0xFF00E5FF)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(p1, 3.0 / zoomScale, dotPaint);
        canvas.drawCircle(p2, 3.0 / zoomScale, dotPaint);
      }
    }
  }

  // ===========================================================================
  // 11. SLAB DRAFTING INTERACTION
  // ===========================================================================

  static void drawSlabDrafting({
    required Canvas canvas,
    required List<Offset> points,
    required Offset? candidatePoint,
    required double zoomScale,
    bool showClosingGuide = true,
  }) {
    if (points.isEmpty) return;

    final safeScale = math.max(zoomScale, 12.0);
    final closeThreshold = math.min(16.0 / math.max(zoomScale, 1.0), 0.20);
    final isCloseSnap = showClosingGuide &&
        candidatePoint != null &&
        points.length >= 3 &&
        (candidatePoint - points.first).distance <= closeThreshold;

    final linePaint = Paint()
      ..color = isCloseSnap ? const Color(0xFF00E676) : const Color(0xFF00E5FF)
      ..strokeWidth = 2.0 / safeScale
      ..style = PaintingStyle.stroke;

    for (int i = 1; i < points.length; i++) {
      canvas.drawLine(points[i - 1], points[i], linePaint);
    }

    if (candidatePoint != null) {
      if (isCloseSnap) {
        canvas.drawLine(
          points.last,
          points.first,
          Paint()
            ..color = const Color(0xFF00E676)
            ..strokeWidth = 2.4 / safeScale
            ..style = PaintingStyle.stroke,
        );
      } else {
        final activePaint = Paint()
          ..color = const Color(0xFFFFD600)
          ..strokeWidth = 1.8 / safeScale
          ..style = PaintingStyle.stroke;
        canvas.drawLine(points.last, candidatePoint, activePaint);

        if (showClosingGuide &&
            (points.length >= 3 ||
                (points.length == 2 &&
                    (candidatePoint - points.last).distance > 1e-4))) {
          _drawDashedLine(
            canvas,
            candidatePoint,
            points.first,
            Paint()
              ..color = const Color(0xCC00E5FF)
              ..strokeWidth = 1.5 / safeScale
              ..style = PaintingStyle.stroke,
            safeScale,
          );
        }
      }
    } else if (showClosingGuide && points.length >= 3) {
      _drawDashedLine(
        canvas,
        points.last,
        points.first,
        Paint()
          ..color = const Color(0xCC00E5FF)
          ..strokeWidth = 1.5 / safeScale
          ..style = PaintingStyle.stroke,
        safeScale,
      );
    }

    for (int i = 0; i < points.length; i++) {
      _drawSlabVertexMarker(
        canvas,
        points[i],
        safeScale: safeScale,
        isStart: i == 0,
        isClosingTarget: i == 0 && isCloseSnap,
      );
    }

    if (candidatePoint != null && !isCloseSnap) {
      canvas.drawCircle(
        candidatePoint,
        5.5 / safeScale,
        Paint()
          ..color = const Color(0xCC000000)
          ..strokeWidth = 2.0 / safeScale
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        candidatePoint,
        4.2 / safeScale,
        Paint()
          ..color = const Color(0xFFFFD600)
          ..strokeWidth = 1.8 / safeScale
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        candidatePoint,
        1.8 / safeScale,
        Paint()..color = const Color(0xFFFFD600),
      );
    }
  }

  static void _drawSlabVertexMarker(
    Canvas canvas,
    Offset point, {
    required double safeScale,
    required bool isStart,
    required bool isClosingTarget,
  }) {
    if (isStart) {
      final primary = isClosingTarget
          ? const Color(0xFF00E676)
          : const Color(0xFF00E5FF);
      canvas.drawCircle(
        point,
        (isClosingTarget ? 13.0 : 10.5) / safeScale,
        Paint()
          ..color = primary.withValues(alpha: isClosingTarget ? 0.32 : 0.22)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        point,
        7.5 / safeScale,
        Paint()
          ..color = const Color(0xDE000000)
          ..strokeWidth = 2.6 / safeScale
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        point,
        6.5 / safeScale,
        Paint()
          ..color = primary
          ..strokeWidth = 2.0 / safeScale
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        point,
        4.0 / safeScale,
        Paint()..color = primary,
      );
      canvas.drawCircle(
        point,
        1.7 / safeScale,
        Paint()..color = Colors.white,
      );
      return;
    }

    canvas.drawCircle(
      point,
      6.0 / safeScale,
      Paint()
        ..color = const Color(0xDE000000)
        ..strokeWidth = 2.4 / safeScale
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      point,
      4.8 / safeScale,
      Paint()..color = const Color(0xFFFFB300),
    );
    canvas.drawCircle(
      point,
      1.6 / safeScale,
      Paint()..color = Colors.white,
    );
  }

  static void _drawDashedLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Paint paint,
    double scale,
  ) {
    final safeScale = scale.isFinite && scale > 0 ? scale : 1.0;
    ArchitectLinePattern.drawLine(
      canvas,
      p1,
      p2,
      paint,
      [6.0 / safeScale, 4.0 / safeScale],
      clip: canvas is! ArchitectVectorCanvas,
    );
  }
}
