import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';
import 'architect_vector_scene.dart';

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
      project.document.viewScales[key] ?? project.dimensionScale.denominator,
      renderScale,
    ).run(body);
  }

  static Rect _localRect(ArchitectAnnotation a) {
    final text = painter(a);
    final fontHeight =
        ArchitectTextScope.current?.height(a.id, roleFor(a)) ?? a.fontSize;
    return boxRect(a, text.size, fontHeight: fontHeight);
  }

  static bool containsPoint(
    ArchitectAnnotation a,
    Offset point, {
    ArchitectProject? project,
    double renderScale = 1,
    double tolerance = 0,
  }) => _withScope(project, renderScale, () {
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
      return cache[height] = Path()
        ..addPolygon(
          [
            rect.topLeft,
            rect.topRight,
            rect.bottomRight,
            rect.bottomLeft,
          ].map(world).toList(),
          true,
        );
    }

    return _withScope(project, renderScale, measure);
  }
}
