import 'architect_vector_scene.dart';
import 'architect_canvas_palette.dart';
import 'architect_line_presentation.dart';
import 'architect_line_pattern.dart';
// === SECTION: TABLE OF CONTENTS ===
// 1. IMPORTS & DEFINITIONS
// 2. MAIN AXIS RENDERING (drawAxes)
// 3. SELECTION & HANDLE DRAWING
// 4. OFFSET & DRAFTING PREVIEW DRAWING
// 5. DASH-DOT & BUBBLE ROUTINES
// ===================================

import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/architect_grid_axis.dart';
import '../models/architect_project.dart';
import '../services/architect_axis_geometry.dart';

// === SECTION: MAIN AXIS RENDERING ===

/// High-performance canvas drawing routines for dynamic architectural grid axes.
class ArchitectGridAxisPainterHelper {
  static void drawAxes({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required ArchitectProject project,
    required double zoomScale,
    String? selectedAxisId,
    StructuralGridAxis? draggedAxisSnapshot,
    bool isDraggingHandle = false,
    bool isMovingAxis = false,
    StructuralGridAxis? moveOriginalAxis,
    Offset? moveCurrentDelta,
    StructuralGridAxis? offsetPreview,
    Offset? draftStart,
    Offset? draftEnd,
    String? draftSnapLabel,
  }) {
    final compact =
        ArchitectTextScope.current?.publication == true &&
        project.activeStorey.isSite;
    // Normal axis paint
    final normalAxisPaint = Paint()
      ..color = palette
          .foreground(
            compact ? ArchitectPaperStyle.rule : const Color(0xFFC62828),
          )
          .withValues(alpha: 0.80)
      ..strokeWidth = ArchitectLinePresentation.stroke(
        zoomScale,
        compact ? .1 : .15,
        canvas: canvas,
        denominator: project.dimensionScale.denominator,
      )
      ..style = PaintingStyle.stroke;

    // Selected axis paint
    final selectedAxisPaint = Paint()
      ..color = const Color(0xFFFF9F0A)
      ..strokeWidth = 2.4 / zoomScale
      ..style = PaintingStyle.stroke;

    for (final axis in project.gridAxes) {
      architectDrawingSources(canvas, {axis.id}, 'axis');
      final isSelected = (axis.id == selectedAxisId);

      // If this axis is currently being stretched via handle drag, use dragged snapshot
      StructuralGridAxis renderAxis = axis;
      if (isSelected && isDraggingHandle && draggedAxisSnapshot != null) {
        renderAxis = draggedAxisSnapshot;
      } else if (isSelected && isMovingAxis && moveCurrentDelta != null) {
        renderAxis = axis.copyWith(
          start: axis.start + moveCurrentDelta,
          end: axis.end + moveCurrentDelta,
        );
      }

      final startRadius = renderAxis.bubbleAtStart
          ? _drawBubble(
              palette: palette,
              canvas: canvas,
              center: renderAxis.start,
              label: renderAxis.name,
              elementId: renderAxis.id,
              zoomScale: zoomScale,
              isSelected: isSelected,
              compact: compact,
            )
          : 0.0;
      final endRadius = renderAxis.bubbleAtEnd
          ? _drawBubble(
              palette: palette,
              canvas: canvas,
              center: renderAxis.end,
              label: renderAxis.name,
              elementId: renderAxis.id,
              zoomScale: zoomScale,
              isSelected: isSelected,
              compact: compact,
            )
          : 0.0;
      if (renderAxis.length > startRadius + endRadius) {
        final direction = renderAxis.direction;
        _drawDashDotLine(
          canvas,
          renderAxis.start + direction * startRadius,
          renderAxis.end - direction * endRadius,
          isSelected ? selectedAxisPaint : normalAxisPaint,
          zoomScale,
        );
      }

      // Draw handles if selected
      if (isSelected) {
        _drawHandles(
          canvas: canvas,
          start: renderAxis.start,
          end: renderAxis.end,
          zoomScale: zoomScale,
        );
      }
    }

    // Offset Preview Line
    if (offsetPreview != null) {
      _drawOffsetPreview(
        canvas: canvas,
        preview: offsetPreview,
        zoomScale: zoomScale,
      );
    }

    // Active Drafting Line
    if (draftStart != null && draftEnd != null) {
      _drawDraftingLine(
        canvas: canvas,
        project: project,
        start: draftStart,
        end: draftEnd,
        snapLabel: draftSnapLabel,
        zoomScale: zoomScale,
      );
    }
  }

  /// Temporary readouts, painted only in the interaction layer.
  static void drawNeighborDistances({
    required Canvas canvas,
    required ArchitectProject project,
    required String? selectedAxisId,
    required double zoomScale,
    required ArchitectCanvasPalette palette,
    Rect? visibleRect,
    bool drawLabels = true,
  }) {
    final axis = project.gridAxes
        .where((a) => a.id == selectedAxisId)
        .firstOrNull;
    if (axis == null) return;
    var origin = (axis.start + axis.end) / 2;
    // Keep the readout near the visible part of a long selected axis.
    if (visibleRect != null) {
      final along = ArchitectAxisGeometry.dot(
        visibleRect.center - axis.start,
        axis.direction,
      ).clamp(0.0, axis.length);
      origin = axis.start + axis.direction * along;
    }
    final paint = Paint()
      ..color = const Color(0xFFFF9F0A)
      ..strokeWidth = 1 / zoomScale;
    for (final neighbor in ArchitectAxisGeometry.neighbors(
      axis,
      project.gridAxes,
    )) {
      final end = origin + axis.normal * neighbor.distance;
      canvas.drawLine(origin, end, paint);
      final tick = axis.direction * (4 / zoomScale);
      for (final p in [origin, end]) {
        canvas.drawLine(p - tick, p + tick, paint);
      }
      if (!drawLabels) continue;
      final tp = ArchitectTextPainter(
        text: TextSpan(
          text: project.formatLength(neighbor.distance.abs()),
          style: TextStyle(
            color: palette.foreground(const Color(0xFF8A4800)),
            fontFamily: 'ArchitectNoto',
            fontSize: 12 / zoomScale,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate((origin.dx + end.dx) / 2, (origin.dy + end.dy) / 2);
      final label = Rect.fromCenter(
        center: Offset.zero,
        width: tp.width + 8 / zoomScale,
        height: tp.height + 4 / zoomScale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(label, Radius.circular(3 / zoomScale)),
        Paint()..color = palette.background,
      );
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  // === SECTION: SELECTION & HANDLE DRAWING ===

  static void _drawHandles({
    required Canvas canvas,
    required Offset start,
    required Offset end,
    required double zoomScale,
  }) {
    final draftingScale = math.max(zoomScale, 80.0);
    final handlePaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..style = PaintingStyle.fill;

    final handleBorder = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5 / draftingScale
      ..style = PaintingStyle.stroke;

    final double handleRadius = 6.0 / draftingScale;

    canvas.drawCircle(start, handleRadius, handlePaint);
    canvas.drawCircle(start, handleRadius, handleBorder);

    canvas.drawCircle(end, handleRadius, handlePaint);
    canvas.drawCircle(end, handleRadius, handleBorder);
  }

  // === SECTION: OFFSET & DRAFTING PREVIEW DRAWING ===

  static void _drawOffsetPreview({
    required Canvas canvas,
    required StructuralGridAxis preview,
    required double zoomScale,
  }) {
    final previewPaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..strokeWidth = 2.0 / zoomScale
      ..style = PaintingStyle.stroke;

    _drawDashedLine(
      canvas,
      preview.start,
      preview.end,
      previewPaint,
      zoomScale,
    );

    if (preview.bubbleAtStart) {
      _drawBubble(
        canvas: canvas,
        center: preview.start,
        label: preview.name,
        zoomScale: zoomScale,
        isSelected: false,
        isGhost: true,
      );
    }
    if (preview.bubbleAtEnd) {
      _drawBubble(
        canvas: canvas,
        center: preview.end,
        label: preview.name,
        zoomScale: zoomScale,
        isSelected: false,
        isGhost: true,
      );
    }
  }

  /// Formats a drafting direction vector's angle starting from 0° in both
  /// directions (`+` clockwise / downward, `-` counter-clockwise / upward),
  /// matching the signed wall angle convention (-180°..+180°).
  static String formatSignedDegrees(Offset delta) {
    if (delta.distanceSquared < 1e-12) return '0°';
    var deg = math.atan2(delta.dy, delta.dx) * 180.0 / math.pi;
    if (deg > 180.0) deg -= 360.0;
    if (deg <= -180.0) deg += 360.0;
    if (deg.abs() < 0.05) return '0°';
    if ((deg.abs() - 180.0).abs() < 0.05) return '180°';
    final absDeg = deg.abs();
    final roundedInt = absDeg.roundToDouble();
    final magText = (absDeg - roundedInt).abs() < 0.05
        ? roundedInt.toStringAsFixed(0)
        : absDeg.toStringAsFixed(1);
    return deg > 0 ? '+$magText°' : '-$magText°';
  }

  static void _drawDraftingLine({
    required Canvas canvas,
    ArchitectProject? project,
    required Offset start,
    required Offset end,
    required double zoomScale,
    String? snapLabel,
  }) {
    final draftPaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..strokeWidth = 1.8 / zoomScale
      ..style = PaintingStyle.stroke;

    _drawDashDotLine(canvas, start, end, draftPaint, zoomScale);

    // Endpoints circles
    final pointDraftingScale = math.max(zoomScale, 80.0);
    final pointPaint = Paint()
      ..color = const Color(0xFF00E5FF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(start, 4.0 / pointDraftingScale, pointPaint);
    canvas.drawCircle(end, 4.0 / pointDraftingScale, pointPaint);

    // Dimension length and signed angle badge at midpoint
    final mid = (start + end) / 2.0;
    final delta = end - start;
    final dist = delta.distance;
    if (dist > 0.4) {
      final lengthText = project != null
          ? project.formatLength(dist)
          : '${dist.toStringAsFixed(2)} m';
      final angleText = formatSignedDegrees(delta);
      final extraLabel =
          snapLabel != null && snapLabel.isNotEmpty && !snapLabel.endsWith('°')
              ? ' ($snapLabel)'
              : '';
      final textSpan = TextSpan(
        text: '$lengthText • $angleText$extraLabel',
        style: TextStyle(
          color: Colors.white,
          fontFamily: 'ArchitectNoto',
          fontSize: 10.0 / zoomScale,
          fontWeight: FontWeight.bold,
          backgroundColor: const Color(0xCC000000),
        ),
      );
      final tp = ArchitectTextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        mid - Offset(tp.width / 2, tp.height / 2 + 12.0 / zoomScale),
      );
    }
  }

  // === SECTION: DASH-DOT & BUBBLE ROUTINES ===

  static double _drawBubble({
    ArchitectCanvasPalette palette = const ArchitectCanvasPalette.light(),
    required Canvas canvas,
    required Offset center,
    required String label,
    required double zoomScale,
    required bool isSelected,
    bool isGhost = false,
    String? elementId,
    bool compact = false,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    final scope = ArchitectTextScope.current;
    final role = compact
        ? ArchitectAnnotationRole.siteAxis
        : ArchitectAnnotationRole.axis;
    final ink = compact
        ? ArchitectPaperStyle.rule
        : palette.isDark
        ? Colors.white
        : const Color(0xFFC62828);
    final localScale = scope != null
        ? scope.height(elementId ?? label, role) / 11
        : 1 / zoomScale;
    canvas.scale(localScale);
    center = Offset.zero;
    zoomScale = 1;

    final textSpan = TextSpan(
      text: label,
      style: TextStyle(
        color: isGhost ? const Color(0xFF00E5FF) : ink,
        fontFamily: 'ArchitectNoto',
        fontSize: 10.5 / zoomScale,
        fontWeight: compact ? FontWeight.normal : FontWeight.bold,
        height: 1.0,
      ),
    );

    // The bubble and label share paper proportions on screen and in print.
    final tp = ArchitectTextPainter(
      elementId: scope == null ? null : elementId ?? label,
      role: role,
      modelScale: localScale,
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();

    // Hug the rendered glyph closely with minimal uniform air around corners.
    final visualH = scope != null
        ? 11.0
        : tp.height * ArchitectDrawingScale.fontCapRatio;
    final double bubbleRadius =
        Offset(tp.width / 2, visualH / 2).distance +
        (scope != null ? 2.0 : 1.5);

    final borderPaint = Paint()
      ..color = isGhost
          ? const Color(0xFF00E5FF)
          : isSelected
          ? const Color(0xFFFF9F0A)
          : compact
          ? ink
          : (palette.isDark
                ? palette.foreground(const Color(0xFFC62828))
                : const Color(0xFFC62828))
      ..strokeWidth = (isSelected ? 2.2 : (compact ? 1.0 : 1.4)) / zoomScale
      ..style = PaintingStyle.stroke;

    if (isGhost) {
      canvas.drawCircle(
        center,
        bubbleRadius,
        Paint()
          ..color = palette.isDark
              ? const Color(0xAA1E2A38)
              : const Color(0xAAFFFFFF),
      );
    }
    canvas.drawCircle(center, bubbleRadius, borderPaint);

    final metrics = tp.computeLineMetrics();
    final glyphCenterY = metrics.isNotEmpty
        ? metrics.first.baseline - visualH / 2
        : tp.height / 2;
    tp.paint(
      canvas,
      center - Offset(tp.width / 2, glyphCenterY),
      cadCenter: center,
    );
    canvas.restore();
    return bubbleRadius * localScale;
  }

  static void _drawDashDotLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Paint paint,
    double zoomScale,
  ) {
    final unit = ArchitectLinePresentation.paper(canvas)
        ? ArchitectDrawingScale(
                ArchitectTextScope.current?.denominator ?? 100,
              ).paperToModel(1) /
              (96 / 25.4)
        : 1 / zoomScale;
    final pattern = [12 * unit, 4 * unit, 2 * unit, 4 * unit];
    if (canvas is ArchitectVectorCanvas) {
      canvas.drawStyledPath(
        Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy),
        paint,
        lineType: 'DASHDOT',
        dashPattern: pattern,
      );
    } else {
      ArchitectLinePattern.drawLine(canvas, p1, p2, paint, pattern);
    }
  }

  static void _drawDashedLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Paint paint,
    double zoomScale,
  ) {
    final pattern = [8 / zoomScale, 5 / zoomScale];
    if (canvas is ArchitectVectorCanvas) {
      canvas.drawStyledPath(
        Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy),
        paint,
        lineType: 'DASHED',
        dashPattern: pattern,
      );
    } else {
      ArchitectLinePattern.drawLine(canvas, p1, p2, paint, pattern);
    }
  }
}
