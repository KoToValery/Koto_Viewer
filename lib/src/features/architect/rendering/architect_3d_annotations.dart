import 'package:flutter/material.dart';

import '../../cad_3d/models/mesh_3d.dart';
import '../../cad_3d/rendering/cad_3d_picking.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';

typedef Architect3dSpotMarker = ({
  ArchitectTerrainSpot spot,
  ArchitectTerrainState state,
  Offset anchor,
  Offset handle,
  Rect badgeRect,
  String label,
});

typedef Architect3dMeasureEntry = ({
  String id,
  Vector3 start,
  Vector3 end,
});

typedef Architect3dMeasureMarker = ({
  String id,
  Vector3 start,
  Vector3 end,
  Offset p1,
  Offset p2,
  Offset anchor,
  Offset handle,
  Rect badgeRect,
  String label,
});

typedef Architect3dLevelMarker = ({
  ArchitectElevationMarker marker,
  Offset anchor,
  Offset elbow,
  Offset handle,
  Rect badgeRect,
  String label,
});

class Architect3dAnnotationPainter extends CustomPainter {
  final Cad3DProjection projection;
  final ArchitectProject project;
  final Vector3? start;
  final Vector3? end;
  final List<Architect3dMeasureEntry> measurements;
  final bool showSpotZ;
  final ArchitectTerrainState? spotStateFilter;
  final String? selectedSpotId;
  final String? hoveredSpotId;
  final String? selectedMeasureId;
  final String? hoveredMeasureId;
  final String? selectedLevelId;
  final String? hoveredLevelId;
  final bool compactTouch;

  const Architect3dAnnotationPainter({
    required this.projection,
    required this.project,
    this.start,
    this.end,
    this.measurements = const [],
    this.showSpotZ = false,
    this.spotStateFilter,
    this.selectedSpotId,
    this.hoveredSpotId,
    this.selectedMeasureId,
    this.hoveredMeasureId,
    this.selectedLevelId,
    this.hoveredLevelId,
    this.compactTouch = false,
  });

  static ({Offset handle, Rect badgeRect}) _placeLeaderAndBadge({
    required Offset anchor,
    required String label,
    required Size size,
    required bool compactTouch,
    required List<Offset> placedHandles,
    double? forcedDx,
    double? forcedDy,
    bool preferFixedHandle = false,
  }) {
    final bounds = Offset.zero & size;
    final maxX = (size.width - 16.0).clamp(16.0, double.infinity);
    final maxY = (size.height - 16.0).clamp(16.0, double.infinity);
    final baseDy = forcedDy ??
        (compactTouch
            ? (anchor.dy < 58 ? 34.0 : -34.0)
            : (anchor.dy < 40 ? 22.0 : -22.0));
    var handle = Offset(
      ((forcedDx ?? 0.0) + anchor.dx).clamp(16.0, maxX),
      (anchor.dy + baseDy).clamp(16.0, maxY),
    );
    if (!preferFixedHandle) {
      for (var step = 0; step < 4; step++) {
        final collides = placedHandles.any((h) => (h - handle).distance < 24.0);
        if (!collides) break;
        final dxShift = (step.isEven ? 1 : -1) * (18.0 * ((step ~/ 2) + 1));
        handle = Offset((handle.dx + dxShift).clamp(16.0, maxX), handle.dy);
      }
    }
    placedHandles.add(handle);

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final bw = tp.width + 10;
    final bh = tp.height + 4;
    tp.dispose();
    final sideRight = forcedDx != null
        ? forcedDx >= 0
        : handle.dx <= size.width - bw - 18;
    final bx = sideRight ? handle.dx + 10 + bw / 2 : handle.dx - 10 - bw / 2;
    final clampedX = bounds.width > bw
        ? bx.clamp(bw / 2 + 2, bounds.width - bw / 2 - 2)
        : bounds.center.dx;
    final clampedY = bounds.height > bh
        ? handle.dy.clamp(bh / 2 + 2, bounds.height - bh / 2 - 2)
        : bounds.center.dy;
    return (
      handle: handle,
      badgeRect: Rect.fromCenter(
        center: Offset(clampedX, clampedY),
        width: bw,
        height: bh,
      ),
    );
  }

  static List<Architect3dMeasureMarker> layoutMeasureMarkers({
    required Cad3DProjection projection,
    required ArchitectProject project,
    required Size size,
    required bool compactTouch,
    required List<Architect3dMeasureEntry> measurements,
    List<Offset>? placedHandles,
  }) {
    if (size.isEmpty || measurements.isEmpty) return const [];
    final bounds = (Offset.zero & size).inflate(16);
    final used = placedHandles ?? <Offset>[];
    final markers = <Architect3dMeasureMarker>[];
    final maxX = (size.width - 16.0).clamp(16.0, double.infinity);
    final maxY = (size.height - 16.0).clamp(16.0, double.infinity);
    for (final entry in measurements) {
      final p1 = projection.project(entry.start);
      final p2 = projection.project(entry.end);
      if (p1 == null || p2 == null) continue;
      if (!bounds.contains(p1) && !bounds.contains(p2)) continue;
      final mid = (p1 + p2) / 2;
      final anchor = Offset(mid.dx.clamp(16.0, maxX), mid.dy.clamp(16.0, maxY));
      final label = project.formatLength(entry.start.distanceTo(entry.end));
      final placed = _placeLeaderAndBadge(
        anchor: anchor,
        label: label,
        size: size,
        compactTouch: compactTouch,
        placedHandles: used,
      );
      markers.add((
        id: entry.id,
        start: entry.start,
        end: entry.end,
        p1: p1,
        p2: p2,
        anchor: anchor,
        handle: placed.handle,
        badgeRect: placed.badgeRect,
        label: label,
      ));
    }
    return markers;
  }

  static List<Architect3dLevelMarker> layoutLevelMarkers({
    required Cad3DProjection projection,
    required ArchitectProject project,
    required Size size,
    required bool compactTouch,
    List<Offset>? placedHandles,
  }) {
    if (size.isEmpty || project.elevationMarkers3d.isEmpty) return const [];
    final bounds = (Offset.zero & size).inflate(1);
    final used = placedHandles ?? <Offset>[];
    final markers = <Architect3dLevelMarker>[];
    for (final marker in project.elevationMarkers3d) {
      final anchor = projection.project(
        Vector3(marker.position.dx, marker.position.dy, marker.elevation),
      );
      if (anchor == null || !bounds.contains(anchor)) continue;
      final side = anchor.dx > size.width - 92 ? -1.0 : 1.0;
      final elbow = anchor + Offset(side * 20, 0);
      final label = project.formatLevel(marker.elevation);
      final placed = _placeLeaderAndBadge(
        anchor: elbow,
        label: label,
        size: size,
        compactTouch: compactTouch,
        placedHandles: used,
        forcedDx: compactTouch ? side * 10 : 0.0,
        forcedDy: compactTouch ? (elbow.dy < 58 ? 34.0 : -34.0) : 0.0,
        preferFixedHandle: !compactTouch,
      );
      markers.add((
        marker: marker,
        anchor: anchor,
        elbow: elbow,
        handle: placed.handle,
        badgeRect: placed.badgeRect,
        label: label,
      ));
    }
    return markers;
  }

  static List<Architect3dSpotMarker> layoutSpotMarkers({
    required Cad3DProjection projection,
    required ArchitectProject project,
    required Size size,
    required bool compactTouch,
    ArchitectTerrainState? stateFilter,
    List<Offset>? placedHandles,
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

    final used = placedHandles ?? <Offset>[];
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
        final placed = _placeLeaderAndBadge(
          anchor: anchor,
          label: label,
          size: size,
          compactTouch: compactTouch,
          placedHandles: used,
        );
        markers.add((
          spot: spot,
          state: state,
          anchor: anchor,
          handle: placed.handle,
          badgeRect: placed.badgeRect,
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

    final sharedHandles = <Offset>[];
    final combinedMeasures = <Architect3dMeasureEntry>[
      ...measurements,
      if (start != null && end != null)
        (id: '_active_measure_', start: start!, end: end!),
    ];
    final measureMarkers = layoutMeasureMarkers(
      projection: projection,
      project: project,
      size: size,
      compactTouch: compactTouch,
      measurements: combinedMeasures,
      placedHandles: sharedHandles,
    );
    final levelMarkers = layoutLevelMarkers(
      projection: projection,
      project: project,
      size: size,
      compactTouch: compactTouch,
      placedHandles: sharedHandles,
    );
    final spotMarkers = showSpotZ
        ? layoutSpotMarkers(
            projection: projection,
            project: project,
            size: size,
            compactTouch: compactTouch,
            stateFilter: spotStateFilter,
            placedHandles: sharedHandles,
          )
        : const <Architect3dSpotMarker>[];

    // In-progress first measurement point (waiting for second point)
    if (start != null && end == null) {
      final first = projection.project(start!);
      if (first != null) _dot(canvas, first, paper, ink);
    }

    // Completed / active 3D measurements
    for (final m in measureMarkers) {
      final isSelected = m.id == selectedMeasureId;
      final isHovered = m.id == hoveredMeasureId;
      final lineAccent = _accentColor(
        isSelected: isSelected,
        isHovered: isHovered,
        idle: const Color(0xff212121),
      );
      final handleAccent = _accentColor(
        isSelected: isSelected,
        isHovered: isHovered,
        idle: const Color(0xFF00BCD4),
      );
      if (isSelected || isHovered) {
        canvas.drawLine(
          m.p1,
          m.p2,
          Paint()
            ..color = lineAccent.withValues(alpha: isSelected ? 0.35 : 0.25)
            ..strokeWidth = 7.0
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.drawLine(m.p1, m.p2, Paint()
        ..color = const Color(0xfaffffff)
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round);
      canvas.drawLine(
        m.p1,
        m.p2,
        Paint()
          ..color = lineAccent
          ..strokeWidth = isSelected ? 2.4 : (isHovered ? 2.0 : 1.35)
          ..strokeCap = StrokeCap.round,
      );
      _dot(
        canvas,
        m.p1,
        paper,
        Paint()
          ..color = lineAccent
          ..strokeWidth = isSelected || isHovered ? 2.0 : 1.25
          ..style = PaintingStyle.stroke,
        radius: isSelected || isHovered ? 4.5 : 3.5,
      );
      _dot(
        canvas,
        m.p2,
        paper,
        Paint()
          ..color = lineAccent
          ..strokeWidth = isSelected || isHovered ? 2.0 : 1.25
          ..style = PaintingStyle.stroke,
        radius: isSelected || isHovered ? 4.5 : 3.5,
      );
      _drawLeaderAndHandle(
        canvas,
        anchor: m.anchor,
        handle: m.handle,
        accent: handleAccent,
        isSelected: isSelected,
        isHovered: isHovered,
        drawAnchorDot: compactTouch || isSelected || isHovered,
      );
      _label(
        canvas,
        m.label,
        m.badgeRect.center,
        bounds,
        _badgeFill(paper, isSelected: isSelected, isHovered: isHovered),
        borderColor: isSelected || isHovered ? handleAccent : null,
      );
    }

    // 3D Elevation marks ("коти")
    for (final m in levelMarkers) {
      final isSelected = m.marker.id == selectedLevelId;
      final isHovered = m.marker.id == hoveredLevelId;
      final accent = _accentColor(
        isSelected: isSelected,
        isHovered: isHovered,
        idle: const Color(0xff212121),
      );
      final handleAccent = _accentColor(
        isSelected: isSelected,
        isHovered: isHovered,
        idle: const Color(0xFF00BCD4),
      );
      final symbolPaint = Paint()
        ..color = accent
        ..strokeWidth = isSelected ? 2.2 : (isHovered ? 1.8 : 1.25)
        ..style = PaintingStyle.stroke;
      final symbol = Path()
        ..moveTo(m.anchor.dx, m.anchor.dy)
        ..lineTo(m.anchor.dx - 5, m.anchor.dy - 8)
        ..lineTo(m.anchor.dx + 5, m.anchor.dy - 8)
        ..close();
      if (isSelected || isHovered) {
        canvas.drawCircle(
          m.anchor,
          9.0,
          Paint()..color = handleAccent.withValues(alpha: isSelected ? 0.28 : 0.20),
        );
      }
      canvas.drawPath(symbol, paper);
      canvas.drawPath(symbol, symbolPaint);
      canvas.drawLine(
        m.anchor,
        m.elbow,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(m.anchor, m.elbow, symbolPaint);
      if (compactTouch || isSelected || isHovered) {
        _drawLeaderAndHandle(
          canvas,
          anchor: m.elbow,
          handle: m.handle,
          accent: handleAccent,
          isSelected: isSelected,
          isHovered: isHovered,
          drawAnchorDot: false,
        );
      }
      _label(
        canvas,
        m.label,
        m.badgeRect.center,
        bounds,
        _badgeFill(paper, isSelected: isSelected, isHovered: isHovered),
        borderColor: isSelected || isHovered ? handleAccent : null,
      );
    }

    // 3D Terrain Spot Z points
    for (final m in spotMarkers) {
      final isSelected = m.spot.id == selectedSpotId;
      final isHovered = m.spot.id == hoveredSpotId;
      final accent = _accentColor(
        isSelected: isSelected,
        isHovered: isHovered,
        idle: const Color(0xFF00BCD4),
      );
      _drawLeaderAndHandle(
        canvas,
        anchor: m.anchor,
        handle: m.handle,
        accent: accent,
        isSelected: isSelected,
        isHovered: isHovered,
        drawAnchorDot: true,
      );
      _label(
        canvas,
        m.label,
        m.badgeRect.center,
        bounds,
        _badgeFill(paper, isSelected: isSelected, isHovered: isHovered),
        borderColor: isSelected || isHovered ? accent : null,
      );
    }
    canvas.restore();
  }

  Color _accentColor({
    required bool isSelected,
    required bool isHovered,
    required Color idle,
  }) => isSelected
      ? const Color(0xFF007CC4)
      : isHovered
      ? const Color(0xFF00B0FF)
      : idle;

  Paint _badgeFill(
    Paint paper, {
    required bool isSelected,
    required bool isHovered,
  }) => isSelected
      ? (Paint()..color = const Color(0xFFE3F2FD))
      : isHovered
      ? (Paint()..color = const Color(0xFFE0F7FA))
      : paper;

  void _drawLeaderAndHandle(
    Canvas canvas, {
    required Offset anchor,
    required Offset handle,
    required Color accent,
    required bool isSelected,
    required bool isHovered,
    required bool drawAnchorDot,
  }) {
    if (drawAnchorDot) {
      canvas.drawCircle(anchor, 4.2, Paint()..color = Colors.white);
      canvas.drawCircle(anchor, 2.8, Paint()..color = accent);
    }
    if ((handle - anchor).distance > 1.0) {
      canvas.drawLine(
        anchor,
        handle,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.90)
          ..strokeWidth = 3.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        anchor,
        handle,
        Paint()
          ..color = accent
          ..strokeWidth = isSelected ? 2.2 : 1.7
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
    final handleRadius = compactTouch ? 7.0 : 5.5;
    if (isSelected || isHovered) {
      canvas.drawCircle(
        handle,
        handleRadius + 4.0,
        Paint()
          ..color = accent.withValues(alpha: isSelected ? 0.35 : 0.25)
          ..style = PaintingStyle.fill,
      );
    }
    canvas.drawCircle(
      handle,
      handleRadius + 1.5,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      handle,
      handleRadius,
      Paint()..color = const Color(0xFF1E1E26),
    );
    canvas.drawCircle(
      handle,
      handleRadius,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2.2 : 1.7,
    );
    canvas.drawCircle(handle, 2.6, Paint()..color = accent);
  }

  void _dot(
    Canvas canvas,
    Offset point,
    Paint paper,
    Paint ink, {
    double radius = 3.5,
  }) {
    canvas.drawCircle(point, radius, paper);
    canvas.drawCircle(point, radius, ink);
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
