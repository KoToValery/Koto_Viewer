import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_wall_arc.dart';
import '../rendering/architect_clearance_badge_layout.dart';
import '../rendering/architect_clearance_obstacles.dart';
import '../rendering/architect_wall_arc_guide.dart';

/// A temporary, screen-space dimension. It never becomes a drawing annotation.
class ArchitectWallArcDimensionOverlay extends StatelessWidget {
  final ArchitectWallArc arc;
  final ArchitectArcDimension dimension;
  final Offset Function(Offset) toScreen;
  final Offset Function(Offset) toModel;
  final String Function(double) format;
  final Path? obstacles;
  final ArchitectClearanceObstacles? indexedObstacles;
  final VoidCallback onEdit;

  const ArchitectWallArcDimensionOverlay({
    super.key,
    required this.arc,
    required this.dimension,
    required this.toScreen,
    required this.toModel,
    required this.format,
    this.obstacles,
    this.indexedObstacles,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 140 || constraints.maxHeight < 200) {
        return const SizedBox.shrink();
      }
      final radius = dimension == ArchitectArcDimension.radius;
      final value = radius ? arc.radius : arc.sagitta;
      final text =
          '${radius ? 'R' : 'h'}=${value.isFinite ? format(value) : '—'}';
      final start = radius && arc.bulge.abs() > 1e-8
          ? arc.center
          : arc.chordMidpoint;
      final a = toScreen(start), b = toScreen(arc.midpoint);
      final preferred = radius
          ? b + const Offset(24, -28)
          : (a + b) / 2 + const Offset(68, 0);
      final available = Rect.fromLTRB(
        8,
        104,
        constraints.maxWidth - 8,
        constraints.maxHeight - 64,
      );
      final index =
          indexedObstacles ??
          ArchitectClearanceObstacles.forPath(obstacles ?? Path());
      final rect = ArchitectClearanceBadgeLayout.place(
        preferred: preferred,
        available: available,
        excluded: const [],
        size: const Size(112, 40),
        intersectsWall: (rect) => index.intersects(
          Rect.fromPoints(toModel(rect.topLeft), toModel(rect.bottomRight)),
        ),
      );
      return ClipRect(
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ArcDimensionPainter(
                    toScreen(arc.start),
                    toScreen(arc.end),
                    toScreen(arc.chordMidpoint),
                    a,
                    b,
                    arc.bulge.abs() > 1e-6,
                    rect,
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: Tooltip(
                message: context.l10n.wallArcDimensionHelp,
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                    side: const BorderSide(color: Color(0xff777777), width: .7),
                  ),
                  child: InkWell(
                    key: const ValueKey('wall-arc-dimension-badge'),
                    borderRadius: BorderRadius.circular(5),
                    onTap: onEdit,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            text,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _ArcDimensionPainter extends CustomPainter {
  final Offset chordStart, chordEnd, chordMid, start, end;
  final bool isCurved;
  final Rect badge;
  _ArcDimensionPainter(
    this.chordStart,
    this.chordEnd,
    this.chordMid,
    this.start,
    this.end,
    this.isCurved,
    this.badge,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final paint = Paint()
      ..color = const Color(0xff656565)
      ..strokeWidth = .8;
    final chord = BimLineGeometry.visibleSegment(chordStart, chordEnd, bounds);
    if (chord != null) {
      ArchitectWallArcGuide.drawDashedLine(
        canvas,
        chord.$1,
        chord.$2,
        paint,
        dashWidth: 5,
        dashSpace: 4,
      );
    }
    if (start.dx.isFinite &&
        start.dy.isFinite &&
        end.dx.isFinite &&
        end.dy.isFinite) {
      final visible = BimLineGeometry.visibleSegment(start, end, bounds);
      if (visible != null) canvas.drawLine(visible.$1, visible.$2, paint);
      final delta = end - start;
      if (delta.distance > 1e-6) {
        final tick = Offset(-delta.dy, delta.dx) / delta.distance * 5;
        if (bounds.inflate(8).contains(start)) {
          canvas.drawLine(start - tick, start + tick, paint);
        }
      }
      if (isCurved && (end - chordMid).distance > 2) {
        ArchitectWallArcGuide.drawDirectionArrow(
          canvas,
          from: chordMid,
          to: end,
          color: const Color(0xFF00838F),
        );
      }
      // Connect a displaced label to its measured line without covering text.
      final closest = BimLineGeometry.closest(badge.center, start, end);
      if (!badge.inflate(4).contains(closest)) {
        canvas.drawLine(closest, badge.center, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ArcDimensionPainter oldDelegate) =>
      chordStart != oldDelegate.chordStart ||
      chordEnd != oldDelegate.chordEnd ||
      chordMid != oldDelegate.chordMid ||
      start != oldDelegate.start ||
      end != oldDelegate.end ||
      isCurved != oldDelegate.isCurved ||
      badge != oldDelegate.badge;
}
