import 'architect_vector_scene.dart';
import 'architect_line_presentation.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_elevation.dart';
import '../models/architect_project.dart';
import '../widgets/architect_elevation_labels.dart';
import '../widgets/architect_section_labels.dart';

void drawArchitectSectionLine(
  Canvas canvas,
  Path path,
  double scale,
  Color color, {
  bool selected = false,
}) {
  final unit = ArchitectLinePresentation.paper(canvas)
      ? ArchitectDrawingScale(
          ArchitectTextScope.current?.denominator ?? 100,
        ).paperToModel(1)
      : (96 / 25.4) / scale;
  architectDrawStyledPath(
    canvas,
    path,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = ArchitectLinePresentation.stroke(
        scale,
        selected ? .18 : .15,
        pixels: selected ? 1 : .8,
        canvas: canvas,
      ),
    lineType: 'DASHED',
    dashPattern: [unit * 1.05, unit * .65],
  );
}

/// Paints in plan metres, with constant screen-size arrows and labels.
void drawArchitectElevationMarkers(
  Canvas canvas,
  ArchitectProject project,
  double scale,
  Color color,
  AppLocalizations l, {
  String? selected,
  Set<String> selectedIds = const {},
  String? fontFamily,
}) {
  void label(
    String value,
    Offset point, {
    Color? ink,
    required String id,
    double sizeFactor = 1,
    bool verticallyCentered = false,
  }) {
    final text = ArchitectTextPainter(
      elementId: id,
      role: ArchitectAnnotationRole.section,
      modelScale: 1 / sizeFactor,
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontSize: 11 * sizeFactor / scale,
          color: ink ?? color,
          fontFamily: fontFamily,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final viewRot = ArchitectTextScope.current?.viewRotationRad ?? 0.0;
    final top = verticallyCentered ? -text.height / 2 : 0.0;
    canvas.save();
    canvas.translate(point.dx, point.dy);
    if (viewRot.abs() > 1e-6) canvas.rotate(-viewRot);
    architectDrawKnockout(
      canvas,
      Path()..addRect(
        Rect.fromLTWH(
          -text.width / 2 - 1 / scale,
          top - .5 / scale,
          text.width + 2 / scale,
          text.height + 1 / scale,
        ),
      ),
      ((ink ?? color).computeLuminance() > .5
              ? const Color(0xff14171a)
              : Colors.white)
          .withValues(alpha: .9),
    );
    text.paint(canvas, Offset(-text.width / 2, top));
    canvas.restore();
  }

  for (final e in project.elevations) {
    if (e.length < .01) continue;
    final symbolScale = ArchitectTextScope.current == null
        ? scale
        : 11 /
              ArchitectTextScope.current!.height(
                e.id,
                ArchitectAnnotationRole.section,
              );
    final isSelected = selected == e.id || selectedIds.contains(e.id);
    final ink = isSelected ? const Color(0xFF00E5FF) : color;
    final paint = Paint()
      ..color = ink
      ..strokeWidth = (isSelected ? 2.5 : 1.2) / symbolScale;
    final marker = Path()
      ..moveTo(e.segments.first.start.dx, e.segments.first.start.dy);
    for (final s in e.segments) {
      marker
        ..lineTo(s.start.dx, s.start.dy)
        ..lineTo(s.end.dx, s.end.dy);
    }
    canvas.drawPath(marker, paint..style = PaintingStyle.stroke);
    final middle = e.segments.lastWhere((s) => s.station <= e.length / 2);
    final centre = middle.start + e.axis * (e.length / 2 - middle.station);
    final tip = centre + e.viewDirection * (20 / symbolScale);
    canvas.drawLine(centre, tip, paint);
    canvas.drawLine(
      tip,
      tip - e.viewDirection * (8 / symbolScale) + e.axis * (5 / symbolScale),
      paint,
    );
    canvas.drawLine(
      tip,
      tip - e.viewDirection * (8 / symbolScale) - e.axis * (5 / symbolScale),
      paint,
    );
    canvas.drawCircle(
      e.segments.first.start,
      (isSelected ? 4.0 : 3.0) / symbolScale,
      paint,
    );
    canvas.drawCircle(
      e.segments.last.end,
      (isSelected ? 4.0 : 3.0) / symbolScale,
      paint,
    );
    label(
      architectElevationLabel(l, e, project.northSymbol?.angle ?? 0),
      centre - e.viewDirection * (22 / symbolScale),
      ink: ink,
      id: e.id,
    );
  }
  for (var i = 0; i < project.sections.length; i++) {
    final s = project.sections[i];
    if (s.length < .01) continue;
    final sectionScale = ArchitectTextScope.current == null
        ? scale
        : 11 /
              ArchitectTextScope.current!.height(
                s.id,
                ArchitectAnnotationRole.section,
              );
    final isSelected = selected == s.id || selectedIds.contains(s.id);
    final ink = isSelected ? const Color(0xFF00E5FF) : color;
    final segments = s.segments;
    final path = Path()
      ..moveTo(segments.first.start.dx, segments.first.start.dy);
    for (final part in segments) {
      path
        ..lineTo(part.start.dx, part.start.dy)
        ..lineTo(part.end.dx, part.end.dy);
    }
    final paint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = (isSelected ? 2.5 : 1.2) / sectionScale;
    architectDrawingSources(canvas, {s.id}, 'section');
    drawArchitectSectionLine(canvas, path, scale, ink, selected: isSelected);
    final marker = architectSectionMarker(s, i);
    for (final p in [segments.first.start, segments.last.end]) {
      final tip = p + s.viewDirection * (18 / sectionScale);
      canvas.drawLine(p, tip, paint);
      canvas.drawLine(
        tip,
        tip -
            s.viewDirection * (6 / sectionScale) +
            s.axis * (4 / sectionScale),
        paint,
      );
      canvas.drawLine(
        tip,
        tip -
            s.viewDirection * (6 / sectionScale) -
            s.axis * (4 / sectionScale),
        paint,
      );
      label(
        marker,
        tip + s.viewDirection * (13 / sectionScale),
        ink: ink,
        id: s.id,
        verticallyCentered: true,
      );
    }
    canvas.drawCircle(
      segments.first.start,
      (isSelected ? 4.0 : 3.0) / sectionScale,
      paint,
    );
    canvas.drawCircle(
      segments.last.end,
      (isSelected ? 4.0 : 3.0) / sectionScale,
      paint,
    );
  }
  final north = project.northSymbol;
  if (north == null) return;
  final capHeight = ArchitectTextScope.current?.height(
    ArchitectNorthSymbol.id,
    ArchitectAnnotationRole.section,
  );
  final unit = (capHeight == null ? 1 / scale : capHeight / 11) * north.scale;
  final p = north.position, d = north.direction;
  final side = Offset(-d.dy, d.dx);
  Offset at(double axial, [double lateral = 0]) =>
      p + (d * axial + side * lateral) * unit;
  final northPaint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2 * unit;
  architectDrawingSources(canvas, const {ArchitectNorthSymbol.id}, 'north');
  switch (north.template) {
    case ArchitectNorthTemplate.compass:
      canvas.drawCircle(p, 15 * unit, northPaint);
      canvas.drawPath(
        Path()..addPolygon([at(23), at(-12, 7), p, at(-12, -7)], true),
        northPaint,
      );
      canvas.drawLine(p, at(23), northPaint);
    case ArchitectNorthTemplate.arrow:
      canvas.drawLine(at(-18), at(23), northPaint);
      canvas.drawPath(
        Path()..addPolygon([at(9, 8), at(23), at(9, -8)], false),
        northPaint,
      );
    case ArchitectNorthTemplate.diamond:
      canvas.drawPath(
        Path()..addPolygon([at(23), at(0, 9), at(-18), at(0, -9)], true),
        northPaint,
      );
      canvas.drawLine(at(-18), at(23), northPaint);
  }
  label(
    l.architectNorthSymbolLetter,
    at(north.template == ArchitectNorthTemplate.compass ? 44 : 39),
    id: ArchitectNorthSymbol.id,
    sizeFactor: north.scale,
  );
}
