import 'package:flutter/material.dart';

import '../../cad_3d/models/mesh_3d.dart';
import '../../cad_3d/rendering/cad_3d_picking.dart';
import '../models/architect_project.dart';

class Architect3dAnnotationPainter extends CustomPainter {
  final Cad3DProjection projection;
  final ArchitectProject project;
  final Vector3? start;
  final Vector3? end;

  const Architect3dAnnotationPainter({
    required this.projection,
    required this.project,
    this.start,
    this.end,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final ink = Paint()
      ..color = const Color(0xff212121)
      ..strokeWidth = 1.25
      ..style = PaintingStyle.stroke;
    final paper = Paint()..color = const Color(0xfaffffff);
    canvas.save();
    canvas.clipRect(bounds);

    final first = start == null ? null : projection.project(start!);
    final second = end == null ? null : projection.project(end!);
    if (first != null) {
      if (second != null) {
        canvas.drawLine(first, second, paper..strokeWidth = 4);
        canvas.drawLine(first, second, ink);
        _dot(canvas, second, paper, ink);
        _label(
          canvas,
          project.formatLength(start!.distanceTo(end!)),
          (first + second) / 2 - const Offset(0, 10),
          bounds,
          paper,
        );
      }
      _dot(canvas, first, paper, ink);
    }

    for (final marker in project.elevationMarkers3d) {
      final anchor = projection.project(
        Vector3(marker.position.dx, marker.position.dy, marker.elevation),
      );
      if (anchor == null || !bounds.inflate(1).contains(anchor)) continue;
      final symbol = Path()
        ..moveTo(anchor.dx, anchor.dy)
        ..lineTo(anchor.dx - 5, anchor.dy - 8)
        ..lineTo(anchor.dx + 5, anchor.dy - 8)
        ..close();
      canvas.drawPath(symbol, paper);
      canvas.drawPath(symbol, ink);
      final side = anchor.dx > size.width - 92 ? -1.0 : 1.0;
      final elbow = anchor + Offset(side * 20, 0);
      canvas.drawLine(anchor, elbow, ink);
      _label(
        canvas,
        project.formatLevel(marker.elevation),
        elbow + Offset(side * 20, -7),
        bounds,
        paper,
      );
    }
    canvas.restore();
  }

  void _dot(Canvas canvas, Offset point, Paint paper, Paint ink) {
    canvas.drawCircle(point, 3.5, paper);
    canvas.drawCircle(point, 3.5, ink);
  }

  void _label(
    Canvas canvas,
    String value,
    Offset center,
    Rect bounds,
    Paint paper,
  ) {
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: const TextStyle(
          color: Color(0xff212121),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final halfWidth = text.width / 2 + 4;
    final halfHeight = text.height / 2 + 2;
    final x = bounds.width > 2 * halfWidth
        ? center.dx.clamp(halfWidth, bounds.width - halfWidth)
        : bounds.center.dx;
    final y = bounds.height > 2 * halfHeight
        ? center.dy.clamp(halfHeight, bounds.height - halfHeight)
        : bounds.center.dy;
    final position = Offset(x, y);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: position,
          width: 2 * halfWidth,
          height: 2 * halfHeight,
        ),
        const Radius.circular(3),
      ),
      paper,
    );
    text.paint(canvas, position - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(Architect3dAnnotationPainter oldDelegate) => true;
}
