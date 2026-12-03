import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_level_format.dart';

/// Compact floating symbol selector bar shown while the Level Marker drafting
/// tool is active and nothing is selected.
class ArchitectLevelSymbolBar extends StatelessWidget {
  final ArchitectLevelSymbol activeSymbol;
  final ValueChanged<ArchitectLevelSymbol> onSelected;

  const ArchitectLevelSymbolBar({
    super.key,
    required this.activeSymbol,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final entries = <(ArchitectLevelSymbol, String)>[
      (ArchitectLevelSymbol.automatic, l.wallAutomatic),
      (ArchitectLevelSymbol.plan, l.architectLevelPlan),
      (ArchitectLevelSymbol.quadrantTarget, l.architectLevelTarget),
      (ArchitectLevelSymbol.diamond, l.architectLevelDiamond),
      (ArchitectLevelSymbol.elevation, l.architectLevelElevation),
      (ArchitectLevelSymbol.elevationFilled, l.architectLevelElevationFilled),
      (ArchitectLevelSymbol.halfFilledTriangle, l.architectLevelHalfFilled),
    ];

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width - 16,
      ),
      child: Material(
        color: const Color(0xEE1E242C),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Colors.white24),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIcon(
                  AppIconId.level,
                  size: 20,
                  color: Colors.cyanAccent,
                ),
                const SizedBox(width: 8),
                Text(
                  l.architectToolLevel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 6),
                for (final (symbol, label) in entries)
                  Tooltip(
                    message: label,
                    child: IconButton(
                      key: ValueKey('architect-level-symbol-${symbol.name}'),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: const EdgeInsets.all(4),
                      onPressed: () => onSelected(symbol),
                      icon: symbol == ArchitectLevelSymbol.automatic
                          ? Icon(
                              Icons.auto_awesome,
                              size: 18,
                              color: activeSymbol == symbol
                                  ? Colors.cyanAccent
                                  : Colors.white70,
                            )
                          : CustomPaint(
                              size: const Size(18, 18),
                              painter: _LevelSymbolPreviewPainter(
                                symbol: symbol,
                                color: activeSymbol == symbol
                                    ? Colors.cyanAccent
                                    : Colors.white70,
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelSymbolPreviewPainter extends CustomPainter {
  final ArchitectLevelSymbol symbol;
  final Color color;

  const _LevelSymbolPreviewPainter({
    required this.symbol,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.34;
    switch (symbol) {
      case ArchitectLevelSymbol.automatic:
      case ArchitectLevelSymbol.plan:
        canvas.drawCircle(center, r, stroke);
        canvas.drawLine(
          Offset(center.dx - r * 1.35, center.dy),
          Offset(center.dx + r * 1.35, center.dy),
          stroke,
        );
        canvas.drawLine(
          Offset(center.dx, center.dy - r * 1.35),
          Offset(center.dx, center.dy + r * 1.35),
          stroke,
        );
      case ArchitectLevelSymbol.quadrantTarget:
        final rect = Rect.fromCircle(center: center, radius: r);
        canvas.drawArc(rect, 0, math.pi / 2, true, fill);
        canvas.drawArc(rect, math.pi, math.pi / 2, true, fill);
        canvas.drawCircle(center, r, stroke);
        canvas.drawLine(
          Offset(center.dx - r * 1.35, center.dy),
          Offset(center.dx + r * 1.35, center.dy),
          stroke,
        );
        canvas.drawLine(
          Offset(center.dx, center.dy - r * 1.35),
          Offset(center.dx, center.dy + r * 1.35),
          stroke,
        );
      case ArchitectLevelSymbol.diamond:
        final path = Path()
          ..moveTo(center.dx, center.dy - r)
          ..lineTo(center.dx + r, center.dy)
          ..lineTo(center.dx, center.dy + r)
          ..lineTo(center.dx - r, center.dy)
          ..close();
        final half = Path()
          ..moveTo(center.dx - r, center.dy)
          ..lineTo(center.dx + r, center.dy)
          ..lineTo(center.dx, center.dy + r)
          ..close();
        canvas.drawPath(half, fill);
        canvas.drawPath(path, stroke);
        canvas.drawLine(
          Offset(center.dx - r * 1.35, center.dy),
          Offset(center.dx + r * 1.35, center.dy),
          stroke,
        );
      case ArchitectLevelSymbol.elevation:
      case ArchitectLevelSymbol.elevationFilled:
      case ArchitectLevelSymbol.halfFilledTriangle:
        final tipY = center.dy + r * 0.85;
        final topY = center.dy - r * 0.9;
        final tri = Path()
          ..moveTo(center.dx - r * 0.25, tipY)
          ..lineTo(center.dx - r * 1.15, topY)
          ..lineTo(center.dx + r * 0.65, topY)
          ..close();
        if (symbol == ArchitectLevelSymbol.elevationFilled) {
          canvas.drawPath(tri, fill);
        } else if (symbol == ArchitectLevelSymbol.halfFilledTriangle) {
          canvas.drawPath(
            Path()
              ..moveTo(center.dx - r * 0.25, tipY)
              ..lineTo(center.dx - r * 0.25, topY)
              ..lineTo(center.dx + r * 0.65, topY)
              ..close(),
            fill,
          );
        }
        canvas.drawPath(tri, stroke);
        canvas.drawLine(
          Offset(center.dx - r * 0.25, tipY),
          Offset(center.dx + r * 1.45, tipY),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _LevelSymbolPreviewPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.color != color;
}
