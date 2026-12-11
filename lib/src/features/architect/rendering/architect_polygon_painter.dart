import 'architect_vector_scene.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/architect_project.dart';
import '../services/architect_polygon_geometry.dart';
import '../services/architect_polygon_editor.dart';
import 'architect_dimension_layout.dart';

/// The same handles and segment dimensions for CAD contours and slabs.
class ArchitectPolygonPainter {
  static const vertexColor = Color(0xFF00BCD4), edgeColor = Color(0xFFFF9800);
  static void draw({
    required Canvas canvas,
    required List<Offset> polygon,
    required double scale,
    required ArchitectUnit unit,
    int? decimals,
    bool handles = false,
    bool showDimensions = true,
    bool invalid = false,
    Path? obstacles,
    (Offset, Offset)? leaderLine,
    double offsetLengthPx = 50.0,
  }) {
    if (polygon.length < 3) return;
    if (invalid) {
      canvas.drawPath(
        Path()..addPolygon(polygon, true),
        Paint()
          ..color = Colors.redAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 / scale,
      );
    }
    final effectiveScale = math.max(scale, 1e-4);

    // Pass 1: Segment dimensions first so offset extension stems/handles always draw on top.
    if (showDimensions) {
      for (var i = 0; i < polygon.length; i++) {
        final a = polygon[i], b = polygon[(i + 1) % polygon.length];
        final n = ArchitectPolygonGeometry.normal(polygon, i);
        dimension(canvas, a, b, n, scale, unit, obstacles: obstacles, decimals: decimals);
      }
    }

    // Pass 2: Handles and offset extension lines on top for crisp visibility at high zoom.
    if (handles) {
      for (var i = 0; i < polygon.length; i++) {
        final a = polygon[i], b = polygon[(i + 1) % polygon.length];
        final mid = (a + b) / 2;
        canvas.drawCircle(a, 3.5 / effectiveScale, Paint()..color = vertexColor);
        canvas.drawCircle(mid, 3.5 / effectiveScale, Paint()..color = edgeColor);

        // Offset leader handles (изнесена линия с точка за селекция и редакция)
        if (offsetLengthPx > 0) {
          final hv = ArchitectPolygonEditor.offsetVertexHandle(
            polygon,
            i,
            scale,
            offsetLengthPx,
          );
          final he = ArchitectPolygonEditor.offsetEdgeHandle(
            polygon,
            i,
            scale,
            offsetLengthPx,
          );

          final extHaloPaint = Paint()
            ..color = const Color(0x88000000)
            ..strokeWidth = 3.0 / effectiveScale
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round;
          final extLinePaintV = Paint()
            ..color = const Color(0xFF00E5FF)
            ..strokeWidth = 1.8 / effectiveScale
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(a, hv, extHaloPaint);
          canvas.drawLine(a, hv, extLinePaintV);
          canvas.drawCircle(a, 2.2 / effectiveScale, Paint()..color = const Color(0xFF00E5FF));

          final extLinePaintE = Paint()
            ..color = const Color(0xFFFF9800)
            ..strokeWidth = 1.8 / effectiveScale
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(mid, he, extHaloPaint);
          canvas.drawLine(mid, he, extLinePaintE);
          canvas.drawCircle(mid, 2.2 / effectiveScale, Paint()..color = const Color(0xFFFF9800));

          // Offset vertex handle (touch grip)
          canvas.drawCircle(
            hv,
            5.5 / effectiveScale,
            Paint()..color = const Color(0xFF1E1E26),
          );
          canvas.drawCircle(
            hv,
            5.5 / effectiveScale,
            Paint()
              ..color = vertexColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5 / effectiveScale,
          );
          canvas.drawCircle(hv, 2.5 / effectiveScale, Paint()..color = vertexColor);

          // Offset edge handle (touch grip)
          canvas.drawCircle(
            he,
            5.5 / effectiveScale,
            Paint()..color = const Color(0xFF1E1E26),
          );
          canvas.drawCircle(
            he,
            5.5 / effectiveScale,
            Paint()
              ..color = edgeColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5 / effectiveScale,
          );
          canvas.drawCircle(he, 2.5 / effectiveScale, Paint()..color = edgeColor);
        }
      }
    }

    // Active leader line during drag
    if (leaderLine != null) {
      final (from, to) = leaderLine;
      final leaderPaint = Paint()
        ..color = const Color(0xFF00E5FF)
        ..strokeWidth = 1.8 / effectiveScale
        ..style = PaintingStyle.stroke;
      canvas.drawLine(from, to, leaderPaint);
      canvas.drawCircle(
        from,
        3.5 / effectiveScale,
        Paint()..color = const Color(0xFF00E5FF),
      );
      canvas.drawCircle(
        to,
        8.0 / effectiveScale,
        Paint()..color = const Color(0x3300E5FF),
      );
      canvas.drawCircle(
        to,
        5.5 / effectiveScale,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 / effectiveScale,
      );
      canvas.drawCircle(to, 3.0 / effectiveScale, Paint()..color = const Color(0xFF00E5FF));
    }
  }

  static void dimension(
    Canvas canvas,
    Offset a,
    Offset b,
    Offset normal,
    double scale,
    ArchitectUnit unit, {
    Path? obstacles,
    int? decimals,
  }) {
    final delta = b - a;
    if (delta.distance < .001) return;
    final u = delta / delta.distance;
    final text =
        unit.format(delta.distance, decimals: decimals);
    final tp = ArchitectTextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xFF006064),
          fontFamily: 'ArchitectNoto',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    var center = (a + b) / 2 + normal * (18 / scale);
    if (obstacles != null) {
      center = ArchitectDimensionLayout.clearTextPosition(
        center,
        Size(
          tp.width * u.dx.abs() + tp.height * u.dy.abs() + 8,
          tp.width * u.dy.abs() + tp.height * u.dx.abs() + 8,
        ),
        scale,
        normal,
        obstacles,
      );
    }
    var angle = math.atan2(u.dy, u.dx);
    if (angle > math.pi / 2 || angle < -math.pi / 2) angle += math.pi;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(1 / scale);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: tp.width + 6,
          height: tp.height + 4,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xF5FFFFFF),
    );
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }
}
