import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_level_format.dart';
import '../rendering/architect_level_symbol_geometry.dart';

Map<ArchitectLevelSymbol, String> architectLevelSymbolLabels(
  AppLocalizations l, {
  required bool showProjectionSymbols,
}) => {
  ArchitectLevelSymbol.automatic: l.wallAutomatic,
  ArchitectLevelSymbol.plan: l.architectLevelPlan,
  ArchitectLevelSymbol.quadrantTarget: l.architectLevelTarget,
  ArchitectLevelSymbol.diamond: l.architectLevelDiamond,
  ArchitectLevelSymbol.elevation: l.architectLevelElevation,
  ArchitectLevelSymbol.elevationFilled: l.architectLevelElevationFilled,
  ArchitectLevelSymbol.halfFilledTriangle: l.architectLevelHalfFilled,
  if (showProjectionSymbols) ...{
    ArchitectLevelSymbol.elevationVertical: l.architectLevelVertical,
    ArchitectLevelSymbol.elevationVerticalFilled:
        l.architectLevelVerticalFilled,
  },
};

/// Compact floating symbol selector bar shown while the Level Marker drafting
/// tool is active and nothing is selected.
class ArchitectLevelSymbolBar extends StatelessWidget {
  final ArchitectLevelSymbol activeSymbol;
  final ValueChanged<ArchitectLevelSymbol> onSelected;
  final bool showProjectionSymbols;

  const ArchitectLevelSymbolBar({
    super.key,
    required this.activeSymbol,
    required this.onSelected,
    this.showProjectionSymbols = false,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final entries = architectLevelSymbolLabels(
      l,
      showProjectionSymbols: showProjectionSymbols,
    );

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
                for (final MapEntry(key: symbol, value: label)
                    in entries.entries)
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
                      icon: ArchitectLevelSymbolIcon(
                        symbol: symbol,
                        color: activeSymbol == symbol
                            ? Colors.cyanAccent
                            : Colors.white70,
                        size: 20,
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

/// A miniature of the drawing symbol; the surrounding control supplies its label.
class ArchitectLevelSymbolIcon extends StatelessWidget {
  final ArchitectLevelSymbol symbol;
  final Color? color;
  final double size;

  const ArchitectLevelSymbolIcon({
    super.key,
    required this.symbol,
    this.color,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? Theme.of(context).colorScheme.onSurface;
    if (symbol == ArchitectLevelSymbol.automatic) {
      return Icon(Icons.auto_awesome_outlined, color: foreground, size: size);
    }
    return CustomPaint(
      size: Size.square(size),
      painter: _LevelSymbolPreviewPainter(symbol, foreground),
    );
  }
}

class _LevelSymbolPreviewPainter extends CustomPainter {
  final ArchitectLevelSymbol symbol;
  final Color color;
  const _LevelSymbolPreviewPainter(this.symbol, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const shelfEnd = 2.5;
    final bounds = ArchitectLevelSymbolGeometry.bounds(symbol, 1, shelfEnd);
    final scale = math.min(
      (size.width - 3) / bounds.width,
      (size.height - 3) / bounds.height,
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-bounds.center.dx, -bounds.center.dy);
    ArchitectLevelSymbolGeometry.paint(
      canvas,
      symbol: symbol,
      s: 1,
      shelfEnd: shelfEnd,
      stroke: Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35 / scale,
      fill: Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LevelSymbolPreviewPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.color != color;
}
