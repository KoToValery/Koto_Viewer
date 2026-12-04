import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Shared directional visual guide for curved wall and CAD arc shaping/editing.
/// Renders the dashed chord and a clear arrowhead indicating the bulge side
/// both in screen-space overlays and in model-space canvas previews.
class ArchitectWallArcGuide {
  const ArchitectWallArcGuide._();

  /// Paints a dashed chord line between [p1] and [p2] plus a directional arrow
  /// from [chordMid] toward [apex] (or [fallbackTarget] when still flat).
  static void paint(
    Canvas canvas, {
    required Offset p1,
    required Offset p2,
    required Offset chordMid,
    required Offset apex,
    Offset? fallbackTarget,
    bool isCurved = true,
    bool drawChord = true,
    double unitScale = 1.0,
    Color chordColor = const Color(0xAA00838F),
    Color arrowColor = const Color(0xFF00838F),
  }) {
    if (drawChord) {
      drawDashedLine(
        canvas,
        p1,
        p2,
        Paint()
          ..color = chordColor
          ..strokeWidth = 1.3 * unitScale
          ..style = PaintingStyle.stroke,
        dashWidth: 6.0 * unitScale,
        dashSpace: 4.0 * unitScale,
      );
    }

    canvas.drawCircle(
      chordMid,
      3.0 * unitScale,
      Paint()
        ..color = arrowColor
        ..style = PaintingStyle.fill,
    );

    final activeDelta = apex - chordMid;
    final hasApex = isCurved && activeDelta.distance > 2.0 * unitScale;
    final target = hasApex
        ? apex
        : (fallbackTarget != null &&
                  (fallbackTarget - chordMid).distance > 2.0 * unitScale
              ? chordMid +
                    ((fallbackTarget - chordMid) /
                            (fallbackTarget - chordMid).distance) *
                        math.min(
                          (fallbackTarget - chordMid).distance,
                          28.0 * unitScale,
                        )
              : null);
    if (target == null) return;

    drawDirectionArrow(
      canvas,
      from: chordMid,
      to: target,
      unitScale: unitScale,
      color: arrowColor,
      dashedShaft: !hasApex,
    );
  }

  /// Paints a crisp directional shaft from [from] to [to] with a filled
  /// triangular arrowhead at [to] indicating bulge direction.
  static void drawDirectionArrow(
    Canvas canvas, {
    required Offset from,
    required Offset to,
    double unitScale = 1.0,
    Color color = const Color(0xFF00838F),
    bool dashedShaft = false,
  }) {
    final delta = to - from;
    final dist = delta.distance;
    if (dist <= 1e-4) return;
    final dir = delta / dist;
    final perp = Offset(-dir.dy, dir.dx);
    final headLength = math.min(12.0 * unitScale, math.max(5.5 * unitScale, dist * 0.55));
    final headHalfWidth = headLength * 0.48;
    final shaftEnd = dist > headLength
        ? to - dir * (headLength * 0.72)
        : from;

    if ((shaftEnd - from).distance > 1e-4) {
      final shaftPaint = Paint()
        ..color = color
        ..strokeWidth = 2.0 * unitScale
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      if (dashedShaft) {
        drawDashedLine(
          canvas,
          from,
          shaftEnd,
          shaftPaint,
          dashWidth: 4.0 * unitScale,
          dashSpace: 3.0 * unitScale,
        );
      } else {
        canvas.drawLine(from, shaftEnd, shaftPaint);
      }
    }

    final base = to - dir * headLength;
    final head = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(base.dx + perp.dx * headHalfWidth, base.dy + perp.dy * headHalfWidth)
      ..lineTo(base.dx - perp.dx * headHalfWidth, base.dy - perp.dy * headHalfWidth)
      ..close();

    // Subtle light halo keeps the direction chevron readable over dark fills.
    canvas.drawPath(
      head,
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = 1.6 * unitScale
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      head,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  static void drawDashedLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Paint paint, {
    double dashWidth = 6,
    double dashSpace = 4,
  }) {
    final delta = p2 - p1;
    final distance = delta.distance;
    if (distance < 1e-4) return;
    final unit = delta / distance;
    var current = 0.0;
    while (current < distance) {
      final start = p1 + unit * current;
      final end = p1 + unit * math.min(current + dashWidth, distance);
      canvas.drawLine(start, end, paint);
      current += dashWidth + dashSpace;
    }
  }
}
