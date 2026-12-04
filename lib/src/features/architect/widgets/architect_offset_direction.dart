import 'package:flutter/material.dart';

class ArchitectOffsetDirectionPainter extends CustomPainter {
  final Offset? start, side;
  final (Offset, Offset)? referenceLine;
  final bool referenceLineConfirmed;
  final Color color;
  ArchitectOffsetDirectionPainter({
    this.start,
    this.side,
    this.referenceLine,
    this.referenceLineConfirmed = false,
    required this.color,
  });
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    if (referenceLine case final line?) {
      final delta = line.$2 - line.$1;
      if (delta.distance > 1) {
        final u = delta / delta.distance;
        if (referenceLineConfirmed) {
          final span = size.longestSide * 1.5;
          canvas.drawLine(
            line.$1 - u * span,
            line.$2 + u * span,
            Paint()
              ..color = color.withValues(alpha: .35)
              ..strokeWidth = 1.25
              ..style = PaintingStyle.stroke,
          );
        }
        canvas.drawLine(
          line.$1,
          line.$2,
          Paint()
            ..color = Colors.white
            ..strokeWidth = referenceLineConfirmed ? 5 : 4.5
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
        canvas.drawLine(
          line.$1,
          line.$2,
          Paint()
            ..color = color
            ..strokeWidth = referenceLineConfirmed ? 2.5 : 2
            ..strokeCap = StrokeCap.round
            ..style = PaintingStyle.stroke,
        );
      }
    }
    final arrowStart = start;
    final arrowSide = side;
    if (arrowStart == null || arrowSide == null) return;
    final delta = arrowSide - arrowStart;
    if (delta.distance < 1) return;
    final u = delta / delta.distance, n = Offset(-u.dy, u.dx);
    final end = arrowStart + u * delta.distance.clamp(30.0, 90.0);
    final path = Path()
      ..moveTo(arrowStart.dx, arrowStart.dy)
      ..lineTo(end.dx, end.dy)
      ..moveTo((end - u * 11 + n * 6).dx, (end - u * 11 + n * 6).dy)
      ..lineTo(end.dx, end.dy)
      ..lineTo((end - u * 11 - n * 6).dx, (end - u * 11 - n * 6).dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant ArchitectOffsetDirectionPainter old) =>
      start != old.start ||
      side != old.side ||
      referenceLine != old.referenceLine ||
      referenceLineConfirmed != old.referenceLineConfirmed ||
      color != old.color;
}
