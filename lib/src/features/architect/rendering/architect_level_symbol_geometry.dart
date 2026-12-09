import 'dart:math' as math;
import 'dart:ui';

import '../models/architect_level_format.dart';

/// Local paper geometry shared by plotted markers and symbol previews.
abstract final class ArchitectLevelSymbolGeometry {
  static const verticalShelf = -1.25;
  static const verticalTop = -4.0;

  static bool isPoint(ArchitectLevelSymbol symbol) => switch (symbol) {
    ArchitectLevelSymbol.automatic ||
    ArchitectLevelSymbol.plan ||
    ArchitectLevelSymbol.quadrantTarget ||
    ArchitectLevelSymbol.diamond => true,
    _ => false,
  };

  static Rect bounds(ArchitectLevelSymbol symbol, double s, double shelfEnd) =>
      isPoint(symbol)
      ? Rect.fromLTRB(-s * 1.30, -s * 1.30, s * 1.30, s * 1.30)
      : Rect.fromLTRB(
          -s,
          s * (symbol.hasVerticalLine ? verticalTop : -1.5),
          shelfEnd,
          0,
        );

  static void paint(
    Canvas canvas, {
    required ArchitectLevelSymbol symbol,
    required double s,
    required double shelfEnd,
    required Paint stroke,
    required Paint fill,
  }) {
    switch (symbol) {
      case ArchitectLevelSymbol.automatic:
      case ArchitectLevelSymbol.plan:
        canvas.drawCircle(Offset.zero, s, stroke);
        canvas.drawLine(Offset(-s * 1.30, 0), Offset(s * 1.30, 0), stroke);
        canvas.drawLine(Offset(0, -s * 1.30), Offset(0, s * 1.30), stroke);
      case ArchitectLevelSymbol.quadrantTarget:
        canvas.drawCircle(Offset.zero, s, stroke);
        final circleRect = Rect.fromCircle(center: Offset.zero, radius: s);
        canvas.drawArc(circleRect, 0, math.pi / 2, true, fill);
        canvas.drawArc(circleRect, math.pi, math.pi / 2, true, fill);
        canvas.drawLine(Offset(-s * 1.30, 0), Offset(s * 1.30, 0), stroke);
        canvas.drawLine(Offset(0, -s * 1.30), Offset(0, s * 1.30), stroke);
      case ArchitectLevelSymbol.diamond:
        final diamondPath = Path()
          ..moveTo(0, -s)
          ..lineTo(s, 0)
          ..lineTo(0, s)
          ..lineTo(-s, 0)
          ..close();
        final halfDiamond = Path()
          ..moveTo(-s, 0)
          ..lineTo(s, 0)
          ..lineTo(0, s)
          ..close();
        canvas.drawPath(halfDiamond, fill);
        canvas.drawPath(diamondPath, stroke);
        canvas.drawLine(Offset(-s * 1.30, 0), Offset(s * 1.30, 0), stroke);
        canvas.drawLine(Offset(0, -s * 1.30), Offset(0, s * 1.30), stroke);
      case ArchitectLevelSymbol.elevation:
      case ArchitectLevelSymbol.elevationFilled:
      case ArchitectLevelSymbol.halfFilledTriangle:
        final tri = Path()
          ..moveTo(0, 0)
          ..lineTo(-s, -s * 1.5)
          ..lineTo(s, -s * 1.5)
          ..close();
        if (symbol == ArchitectLevelSymbol.elevationFilled) {
          canvas.drawPath(tri, fill);
        } else if (symbol == ArchitectLevelSymbol.halfFilledTriangle) {
          canvas.drawPath(
            Path()
              ..moveTo(0, 0)
              ..lineTo(0, -s * 1.5)
              ..lineTo(s, -s * 1.5)
              ..close(),
            fill,
          );
        }
        canvas.drawPath(tri, stroke);
        canvas.drawLine(Offset.zero, Offset(shelfEnd, 0), stroke);
      case ArchitectLevelSymbol.elevationVertical:
      case ArchitectLevelSymbol.elevationVerticalFilled:
        final shelfY = s * verticalShelf;
        if (symbol == ArchitectLevelSymbol.elevationVerticalFilled) {
          canvas.drawPath(
            Path()
              ..moveTo(-s, shelfY)
              ..lineTo(0, shelfY)
              ..lineTo(0, 0)
              ..close(),
            fill,
          );
        }
        canvas.drawLine(Offset(-s, shelfY), Offset.zero, stroke);
        canvas.drawLine(Offset(-s, shelfY), Offset(shelfEnd, shelfY), stroke);
        canvas.drawLine(Offset(0, s * verticalTop), Offset.zero, stroke);
        canvas.drawLine(Offset(-s * .75, 0), Offset(s * .75, 0), stroke);
    }
  }
}
