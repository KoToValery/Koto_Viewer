import 'package:flutter/material.dart';

import '../../cad_3d/models/mesh_3d.dart';
import '../../cad_3d/rendering/cad_3d_picking.dart';
import '../models/architect_project.dart';

typedef Architect3dSpotMarker = ({
  ArchitectTerrainSpot spot,
  ArchitectTerrainState state,
  Offset anchor,
  Offset handle,
  Rect badgeRect,
  String label,
});

class Architect3dAnnotationPainter extends CustomPainter {
  final Cad3DProjection projection;
  final ArchitectProject project;
  final Vector3? start;
  final Vector3? end;
  final bool showSpotZ;
  final ArchitectTerrainState? spotStateFilter;
  final String? selectedSpotId;
  final String? hoveredSpotId;
  final bool compactTouch;

  const Architect3dAnnotationPainter({
    required this.projection,
    required this.project,
    this.start,
    this.end,
    this.showSpotZ = false,
    this.spotStateFilter,
    this.selectedSpotId,
    this.hoveredSpotId,
    this.compactTouch = false,
  });

  static List<Architect3dSpotMarker> layoutSpotMarkers({
    required Cad3DProjection projection,
    required ArchitectProject project,
    required Size size,
    required bool compactTouch,
    ArchitectTerrainState? stateFilter,
  }) {
    if (size.isEmpty) return const [];
    final bounds = Offset.zero & size;
    final elevUnit = terrainElevationUnit(project.units, project.levelUnits);
    final entries =
        <(ArchitectTerrainSurface surface, ArchitectTerrainState state)>[
          if (stateFilter == null ||
              stateFilter == ArchitectTerrainState.proposed)
            if (stateFilter == ArchitectTerrainState.proposed ||
                project.isLayerVisible(ArchitectLayer.terrainProposedLayerId))
              (project.proposedTerrain, ArchitectTerrainState.proposed),
          if (stateFilter == null ||
              stateFilter == ArchitectTerrainState.existing)
            if (stateFilter == ArchitectTerrainState.existing ||
                project.isLayerVisible(ArchitectLayer.terrainExistingLayerId))
              (project.existingTerrain, ArchitectTerrainState.existing),
        ];

    final placedHandles = <Offset>[];
    final markers = <Architect3dSpotMarker>[];
    for (final (surface, state) in entries) {
      for (final spot in surface.spots) {
        if (!spot.isManualSpot) continue;
        final relZ = spot.effectiveRelative(surface.datumElevation);
        final anchor = projection.project(
          Vector3(spot.position.dx, spot.position.dy, relZ),
        );
        if (anchor == null || !bounds.inflate(1).contains(anchor)) continue;
        final label = surface.datumElevation.abs() > 1e-4
            ? '${elevUnit.toUnit(spot.effectiveAbsolute(surface.datumElevation)).toStringAsFixed(2)} ${elevUnit.symbol}'
            : project.formatLevel(relZ);

        // Phone uses a tall offset leader line + handle dot so fingers don't cover the point.
        final baseDy = compactTouch
            ? (anchor.dy < 58 ? 34.0 : -34.0)
            : (anchor.dy < 40 ? 22.0 : -22.0);
        var handle = Offset(
          anchor.dx.clamp(16.0, (size.width - 16.0).clamp(16.0, double.infinity)),
          (anchor.dy + baseDy).clamp(16.0, (size.height - 16.0).clamp(16.0, double.infinity)),
        );
        for (var step = 0; step < 4; step++) {
          final collides = placedHandles.any((h) => (h - handle).distance < 24.0);
          if (!collides) break;
          final dxShift = (step.isEven ? 1 : -1) * (18.0 * ((step ~/ 2) + 1));
          handle = Offset(
            (handle.dx + dxShift).clamp(
              16.0,
              (size.width - 16.0).clamp(16.0, double.infinity),
            ),
            handle.dy,
          );
        }
        placedHandles.add(handle);

        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final bw = tp.width + 10;
        final bh = tp.height + 4;
        tp.dispose();
        final sideRight = handle.dx <= size.width - bw - 18;
        final bx = sideRight
            ? handle.dx + 10 + bw / 2
            : handle.dx - 10 - bw / 2;
        final clampedX = bounds.width > bw
            ? bx.clamp(bw / 2 + 2, bounds.width - bw / 2 - 2)
            : bounds.center.dx;
        final clampedY = bounds.height > bh
            ? handle.dy.clamp(bh / 2 + 2, bounds.height - bh / 2 - 2)
            : bounds.center.dy;
        final badgeRect = Rect.fromCenter(
          center: Offset(clampedX, clampedY),
          width: bw,
          height: bh,
        );
        markers.add((
          spot: spot,
          state: state,
          anchor: anchor,
          handle: handle,
          badgeRect: badgeRect,
          label: label,
        ));
      }
    }
    return markers;
  }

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

    if (showSpotZ) {
      final spotMarkers = layoutSpotMarkers(
        projection: projection,
        project: project,
        size: size,
        compactTouch: compactTouch,
        stateFilter: spotStateFilter,
      );
      for (final m in spotMarkers) {
        final isSelected = m.spot.id == selectedSpotId;
        final isHovered = m.spot.id == hoveredSpotId;
        final accent = isSelected
            ? const Color(0xFF007CC4)
            : isHovered
            ? const Color(0xFF38BDF8)
            : const Color(0xFF00BCD4);
        final halo = Paint()
          ..color = Colors.white.withValues(alpha: 0.90)
          ..strokeWidth = 3.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        final leader = Paint()
          ..color = accent
          ..strokeWidth = isSelected ? 2.2 : 1.7
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;

        // Terrain anchor point + leader line to selectable handle point
        canvas.drawCircle(m.anchor, 4.2, Paint()..color = Colors.white);
        canvas.drawCircle(m.anchor, 2.8, Paint()..color = accent);
        canvas.drawLine(m.anchor, m.handle, halo);
        canvas.drawLine(m.anchor, m.handle, leader);

        final handleRadius = compactTouch ? 7.0 : 5.5;
        canvas.drawCircle(
          m.handle,
          handleRadius + 1.5,
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
        canvas.drawCircle(
          m.handle,
          handleRadius,
          Paint()..color = const Color(0xFF1E1E26),
        );
        canvas.drawCircle(
          m.handle,
          handleRadius,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? 2.2 : 1.7,
        );
        canvas.drawCircle(m.handle, 2.6, Paint()..color = accent);

        _label(
          canvas,
          m.label,
          m.badgeRect.center,
          bounds,
          paper,
          borderColor: isSelected ? accent : null,
        );
      }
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
    Paint paper, {
    Color? borderColor,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: value,
        style: const TextStyle(
          color: Color(0xff212121),
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final halfWidth = text.width / 2 + 5;
    final halfHeight = text.height / 2 + 2;
    final x = bounds.width > 2 * halfWidth
        ? center.dx.clamp(halfWidth, bounds.width - halfWidth)
        : bounds.center.dx;
    final y = bounds.height > 2 * halfHeight
        ? center.dy.clamp(halfHeight, bounds.height - halfHeight)
        : bounds.center.dy;
    final position = Offset(x, y);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: position,
        width: 2 * halfWidth,
        height: 2 * halfHeight,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(rrect, paper);
    if (borderColor != null) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    text.paint(canvas, position - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(Architect3dAnnotationPainter oldDelegate) => true;
}
