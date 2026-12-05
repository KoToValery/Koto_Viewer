import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';
import 'architect_vector_scene.dart';

/// Resolved world-space geometry for a multileader annotation's pointer,
/// shoulder bend, and text box attachment edge.
typedef ArchitectLeaderGeometry = ({
  Offset arrowPoint,
  Offset landingPoint,
  Offset attachPoint,
});

/// Which visual part of a leader annotation was hit during pointer interaction.
enum ArchitectLeaderHitPart { none, text, leaderLine }

/// The same measured, rotated outline is used for ink, picking and selection.
class ArchitectAnnotationLayout {
  static final _outlines = Expando<Map<double, Path>>();
  static ArchitectAnnotationRole roleFor(ArchitectAnnotation a) => a.hasLeader
      ? ArchitectAnnotationRole.leaderNote
      : ArchitectAnnotationRole.ordinary;

  static ArchitectTextPainter painter(ArchitectAnnotation a, {Color? color}) =>
      ArchitectTextPainter(
        elementId: a.id,
        role: roleFor(a),
        modelScale: 1,
        textAlign: a.alignment,
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: a.text,
          style: TextStyle(
            fontFamily: 'ArchitectNoto',
            fontSize: a.fontSize,
            color: color ?? Color(a.colorValue),
            fontWeight:
                FontWeight.values[(a.fontWeight ~/ 100 - 1).clamp(0, 8)],
            fontStyle: a.italic ? FontStyle.italic : FontStyle.normal,
            decoration: a.underline
                ? TextDecoration.underline
                : TextDecoration.none,
          ),
        ),
      )..layout();

  static Rect boxRect(
    ArchitectAnnotation a,
    Size textSize, {
    double? fontHeight,
  }) {
    if (!a.bordered) return Offset.zero & textSize;
    final h = fontHeight ?? a.fontSize;
    final padX = h * 0.30;
    final padY = h * 0.15;
    return Rect.fromLTRB(
      -padX,
      -padY,
      textSize.width + padX,
      textSize.height + padY,
    );
  }

  static String _scopeViewKey(ArchitectProject project) {
    final id = project.activeStoreyId;
    return id.startsWith('view:')
        ? project.document.viewScales.keys
                  .where((k) => k.endsWith(':${id.substring(5)}'))
                  .firstOrNull ??
              'elevation:${id.substring(5)}'
        : 'plan:$id';
  }

  static T _withScope<T>(
    ArchitectProject? project,
    double renderScale,
    T Function() body,
  ) {
    if (ArchitectTextScope.current != null || project == null) return body();
    final key = _scopeViewKey(project);
    return ArchitectTextScope(
      project.document,
      key,
      project.document.annotationScaleFor(key, project.dimensionScale.denominator),
      renderScale,
    ).run(body);
  }

  static Rect _localRect(ArchitectAnnotation a) {
    final text = painter(a);
    final fontHeight =
        ArchitectTextScope.current?.height(a.id, roleFor(a)) ?? a.fontSize;
    return boxRect(a, text.size, fontHeight: fontHeight);
  }

  static bool _containsTextLocal(
    ArchitectAnnotation a,
    Offset point,
    double tolerance,
  ) {
    final rect = _localRect(a).inflate(tolerance);
    final delta = point - a.position;
    final angle = a.rotationDeg * math.pi / 180;
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);
    final local = Offset(
      delta.dx * cosA + delta.dy * sinA,
      -delta.dx * sinA + delta.dy * cosA,
    );
    return rect.contains(local);
  }

  static double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.distanceSquared;
    if (lenSq <= 1e-12) return (p - a).distance;
    final t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq;
    final clamped = t.clamp(0.0, 1.0);
    return (p - (a + ab * clamped)).distance;
  }

  static double _shoulderLength(ArchitectAnnotation a, double fontHeight) =>
      math.max(a.leaderLandingLength * fontHeight * 1.1, fontHeight * 0.6);

  static ArchitectLeaderGeometry? _leaderGeometryUnscoped(
    ArchitectAnnotation a,
  ) {
    if (!a.hasLeader || a.leaderArrowPoint == null) return null;
    final arrowPt = a.leaderArrowPoint!;
    final fontHeight =
        ArchitectTextScope.current?.height(a.id, roleFor(a)) ?? a.fontSize;
    final shoulderLen = _shoulderLength(a, fontHeight);
    if (a.text.trim().isEmpty) {
      final landingPt = a.leaderLandingPoint ?? a.position;
      final dirX = landingPt.dx >= arrowPt.dx ? 1.0 : -1.0;
      return (
        arrowPoint: arrowPt,
        landingPoint: landingPt,
        attachPoint: landingPt + Offset(dirX * shoulderLen, 0),
      );
    }
    final rect = _localRect(a);
    final angle = a.rotationDeg * math.pi / 180;
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);
    Offset world(Offset p) =>
        a.position +
        Offset(p.dx * cosA - p.dy * sinA, p.dx * sinA + p.dy * cosA);
    final boxCenter = world(rect.center);
    final toCenter = boxCenter - arrowPt;
    final attachLeft = (toCenter.dx * cosA + toCenter.dy * sinA) >= 0;
    final attachPt = world(
      Offset(attachLeft ? rect.left : rect.right, rect.center.dy),
    );
    final outDir = attachLeft ? Offset(-cosA, -sinA) : Offset(cosA, sinA);
    final landingPt = attachPt + outDir * shoulderLen;
    return (
      arrowPoint: arrowPt,
      landingPoint: landingPt,
      attachPoint: attachPt,
    );
  }

  /// Computes the connected pointer tip, landing bend, and box attachment point.
  static ArchitectLeaderGeometry? leaderGeometry(
    ArchitectAnnotation a, {
    ArchitectProject? project,
    double renderScale = 1,
  }) => _withScope(project, renderScale, () => _leaderGeometryUnscoped(a));

  /// Positions a newly placed leader annotation so its shoulder bend sits at
  /// [landingPoint] cleanly outside the text border box.
  static Offset positionForLeaderPlacement(
    ArchitectAnnotation draft, {
    required Offset arrowPoint,
    required Offset landingPoint,
    ArchitectProject? project,
    double renderScale = 1,
  }) => _withScope(project, renderScale, () {
    final rect = _localRect(draft);
    final fontHeight =
        ArchitectTextScope.current?.height(draft.id, roleFor(draft)) ??
        draft.fontSize;
    final shoulderLen = _shoulderLength(draft, fontHeight);
    final textOnRight = landingPoint.dx >= arrowPoint.dx;
    return Offset(
      textOnRight
          ? landingPoint.dx + shoulderLen - rect.left
          : landingPoint.dx - shoulderLen - rect.right,
      landingPoint.dy - rect.center.dy,
    );
  });

  /// Distinguishes hitting the text box vs hitting the leader/shoulder line.
  static ArchitectLeaderHitPart hitTestLeader(
    ArchitectAnnotation a,
    Offset point, {
    ArchitectProject? project,
    double renderScale = 1,
    double textTolerance = 0,
    double? lineTolerance,
  }) => _withScope(project, renderScale, () {
    if (_containsTextLocal(a, point, textTolerance)) {
      return ArchitectLeaderHitPart.text;
    }
    final geom = _leaderGeometryUnscoped(a);
    if (geom == null) return ArchitectLeaderHitPart.none;
    final tol = lineTolerance ?? textTolerance;
    final dLeader = _distanceToSegment(point, geom.arrowPoint, geom.landingPoint);
    final dShoulder = _distanceToSegment(
      point,
      geom.landingPoint,
      geom.attachPoint,
    );
    final dTip = (point - geom.arrowPoint).distance;
    if (math.min(math.min(dLeader, dShoulder), dTip) <= tol) {
      return ArchitectLeaderHitPart.leaderLine;
    }
    return ArchitectLeaderHitPart.none;
  });

  static bool containsPoint(
    ArchitectAnnotation a,
    Offset point, {
    ArchitectProject? project,
    double renderScale = 1,
    double tolerance = 0,
    bool includeLeader = false,
    double? leaderTolerance,
  }) => _withScope(project, renderScale, () {
    if (_containsTextLocal(a, point, tolerance)) return true;
    if (!includeLeader || !a.hasLeader) return false;
    return hitTestLeader(
          a,
          point,
          textTolerance: tolerance,
          lineTolerance: leaderTolerance ?? tolerance,
        ) ==
        ArchitectLeaderHitPart.leaderLine;
  });

  static Path outline(
    ArchitectAnnotation a, {
    ArchitectProject? project,
    double renderScale = 1,
  }) {
    Path measure() {
      final height =
          ArchitectTextScope.current?.fontSize(a.id, roleFor(a)) ?? a.fontSize;
      final cache = _outlines[a] ??= <double, Path>{};
      if (cache.containsKey(height)) return cache[height]!;
      final angle = a.rotationDeg * math.pi / 180;
      Offset world(Offset p) =>
          a.position +
          Offset(
            p.dx * math.cos(angle) - p.dy * math.sin(angle),
            p.dx * math.sin(angle) + p.dy * math.cos(angle),
          );
      final rect = _localRect(a);
      final path = Path()
        ..addPolygon(
          [
            rect.topLeft,
            rect.topRight,
            rect.bottomRight,
            rect.bottomLeft,
          ].map(world).toList(),
          true,
        );
      final geom = _leaderGeometryUnscoped(a);
      if (geom != null) {
        path
          ..moveTo(geom.arrowPoint.dx, geom.arrowPoint.dy)
          ..lineTo(geom.landingPoint.dx, geom.landingPoint.dy)
          ..lineTo(geom.attachPoint.dx, geom.attachPoint.dy);
      }
      return cache[height] = path;
    }

    return _withScope(project, renderScale, measure);
  }
}
