import 'package:flutter/material.dart';

import '../models/architect_contour.dart';
import '../models/architect_project.dart';
import '../services/architect_decorative_geometry.dart';
import '../services/architect_polygon_geometry.dart';
import 'architect_offset_grip.dart';
import 'architect_polygon_painter.dart';

class ArchitectDecorativeStudioPainter extends CustomPainter {
  final ArchitectDecorativeElement element;
  final bool isFront;
  final bool invalid;
  final Offset Function(Offset) toScreen;
  final double scale;
  final ArchitectUnit unit;
  final int decimals;
  final int? previewRing;
  final List<Offset>? preview;
  final ArchitectOffsetGrip? grip;
  final List<Offset> handles;
  final List<Offset> draft;
  final List<List<Offset>> draftHoles;
  final List<Offset> draftGuide;
  final bool showDraftDimensions;
  final List<(Offset, Offset)> guides;
  final List<Path> referencePaths;

  const ArchitectDecorativeStudioPainter({
    required this.element,
    required this.isFront,
    required this.invalid,
    required this.toScreen,
    required this.scale,
    required this.unit,
    required this.decimals,
    required this.previewRing,
    required this.preview,
    required this.grip,
    required this.handles,
    required this.draft,
    this.draftHoles = const [],
    this.draftGuide = const [],
    this.showDraftDimensions = true,
    required this.guides,
    this.referencePaths = const [],
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final maxX = isFront ? element.spanLength : element.depth;
    final maxY = element.height;
    final boxRect = Rect.fromPoints(
      toScreen(Offset(0, maxY)),
      toScreen(Offset(maxX, 0)),
    );

    // Draw background grid box
    canvas.drawRect(boxRect, Paint()..color = const Color(0xFFF8FAFC));
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0;
    for (var i = 1; i < 4; i++) {
      final gx = boxRect.left + boxRect.width * (i / 4);
      final gy = boxRect.top + boxRect.height * (i / 4);
      canvas.drawLine(
        Offset(gx, boxRect.top),
        Offset(gx, boxRect.bottom),
        gridPaint,
      );
      canvas.drawLine(
        Offset(boxRect.left, gy),
        Offset(boxRect.right, gy),
        gridPaint,
      );
    }
    canvas.drawRect(
      boxRect,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final path = isFront
        ? ArchitectDecorativeGeometry.frontPath(element)
        : ArchitectDecorativeGeometry.sidePath(element);

    // Transform local (0..maxX, 0..maxY) path to screen
    final p0 = toScreen(Offset.zero);
    final px = toScreen(const Offset(1, 0)) - p0;
    final py = toScreen(const Offset(0, 1)) - p0;
    final m = Matrix4.identity()
      ..setEntry(0, 0, px.dx)
      ..setEntry(1, 0, px.dy)
      ..setEntry(0, 1, py.dx)
      ..setEntry(1, 1, py.dy)
      ..setEntry(0, 3, p0.dx)
      ..setEntry(1, 3, p0.dy);
    final screenPath = path.transform(m.storage);

    final referencePaint = Paint()
      ..color = const Color(0xFFB8C0C7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final reference in referencePaths) {
      canvas.drawPath(reference.transform(m.storage), referencePaint);
    }

    canvas.drawPath(screenPath, Paint()..color = const Color(0x3300838F));
    canvas.drawPath(
      screenPath,
      Paint()
        ..color = invalid ? const Color(0xFFD32F2F) : const Color(0xFF006064)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final rings = isFront
        ? [element.frontPolygon, ...element.frontHoles]
        : [element.sidePolygon, ...element.sideHoles];
    canvas.save();
    canvas.scale(scale);
    for (final (ring, points) in rings.indexed) {
      _dimensions(canvas, ring == previewRing ? preview ?? points : points);
    }
    if (showDraftDimensions) _dimensions(canvas, draft, closed: false);
    canvas.restore();

    // Draw draggable vertices & midpoint add handles
    for (var i = 0; i < handles.length; i++) {
      final a = handles[i];
      final b = handles[(i + 1) % handles.length];
      final mid = toScreen((a + b) / 2);
      canvas.drawCircle(mid, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        mid,
        4.5,
        Paint()
          ..color = const Color(0xFF00ACC1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    for (final pt in handles) {
      final s = toScreen(pt);
      canvas.drawCircle(s, 7.0, Paint()..color = const Color(0xFF00838F));
      canvas.drawCircle(
        s,
        7.0,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
    grip?.paint(canvas);

    final guidePaint = Paint()
      ..color = const Color(0xB000838F)
      ..strokeWidth = 1;
    for (final (a, b) in guides) {
      canvas.drawLine(toScreen(a), toScreen(b), guidePaint);
    }
    if (draft.isNotEmpty) {
      final points = draft.map(toScreen).toList();
      final path = points.length > 2
          ? ArchitectContour.path(points, [
              for (final hole in draftHoles) hole.map(toScreen).toList(),
            ])
          : (Path()..addPolygon(points, false));
      if (points.length > 2) {
        canvas.drawPath(path, Paint()..color = const Color(0x2200838F));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF00838F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      for (final point in showDraftDimensions ? points : const <Offset>[]) {
        canvas.drawCircle(point, 3, Paint()..color = const Color(0xFF00838F));
      }
    }
    if (draftGuide.length >= 2) {
      canvas.drawPath(
        Path()..addPolygon(draftGuide.map(toScreen).toList(), false),
        guidePaint..style = PaintingStyle.stroke,
      );
    }
  }

  void _dimensions(Canvas canvas, List<Offset> points, {bool closed = true}) {
    if (points.length < 2) return;
    for (var i = 0; i < (closed ? points.length : points.length - 1); i++) {
      final a = toScreen(points[i]);
      final b = toScreen(points[(i + 1) % points.length]);
      if ((b - a).distance < 12) continue;
      final n = closed
          ? ArchitectPolygonGeometry.normal(points, i)
          : Offset(
                  -(points[i + 1] - points[i]).dy,
                  (points[i + 1] - points[i]).dx,
                ) /
                (points[i + 1] - points[i]).distance;
      ArchitectPolygonPainter.dimension(
        canvas,
        a / scale,
        b / scale,
        Offset(n.dx, -n.dy),
        scale,
        unit,
        decimals: decimals,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ArchitectDecorativeStudioPainter oldDelegate) =>
      true;
}
