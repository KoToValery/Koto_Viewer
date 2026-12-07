import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/geometry/bim_polygon_geometry.dart';
import '../../bim_editing/geometry/bim_transform_2d.dart';
import '../../bim_projects/controllers/bim_viewport_controller.dart';
import '../models/architect_project.dart';
import 'architect_canvas_palette.dart';
import 'architect_vector_scene.dart';

class ArchitectSiteClearanceBadge {
  final ArchitectSiteClearance clearance;
  final String labelText;
  final Offset anchorModel;
  final Offset labelCenterModel;
  final Size sizeModel;
  final Offset perpendicular;

  const ArchitectSiteClearanceBadge({
    required this.clearance,
    required this.labelText,
    required this.anchorModel,
    required this.labelCenterModel,
    required this.sizeModel,
    required this.perpendicular,
  });

  bool get hasLeader => (labelCenterModel - anchorModel).distance > 1e-6;
  bool get isOutside => clearance.isOutside;
}

abstract final class ArchitectSiteParcelPainter {
  static ({
    ArchitectTextPainter painter,
    double width,
    double visualHeight,
    double glyphCenterY,
  })
  _measureLabel({
    required String value,
    required String roleId,
    required ArchitectAnnotationRole annotationRole,
    required double fallbackFontSize,
    required Color color,
    required FontWeight fontWeight,
  }) {
    final scope = ArchitectTextScope.current;
    final tp = ArchitectTextPainter(
      elementId: scope == null ? null : roleId,
      modelScale: scope == null ? null : 1,
      role: annotationRole,
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: fallbackFontSize,
          fontWeight: fontWeight,
          height: 1.0,
        ),
      ),
    )..layout();
    final visualHeight = scope != null
        ? scope.height(roleId, annotationRole)
        : tp.height * ArchitectDrawingScale.fontCapRatio;
    final metrics = tp.computeLineMetrics();
    final glyphCenterY = metrics.isNotEmpty
        ? metrics.first.baseline - visualHeight / 2
        : tp.height / 2;
    return (
      painter: tp,
      width: tp.width,
      visualHeight: visualHeight,
      glyphCenterY: glyphCenterY,
    );
  }

  static List<ArchitectSiteClearanceBadge> layoutClearances({
    required ArchitectSiteParcel parcel,
    required List<List<Offset>> building,
    required String Function(double meters) formatLength,
    required AppLocalizations? l10n,
    required double scale,
    required double viewRotationRad,
    double tick = 0,
  }) {
    final effTick = tick > 0 ? tick : 4.0 / scale;
    final pad = effTick / 3;
    final labels = <Rect>[];
    Offset rotation(Offset p) =>
        BimTransform2D.rotate(p, Offset.zero, viewRotationRad);
    Offset unrotate(Offset p) =>
        BimTransform2D.rotate(p, Offset.zero, -viewRotationRad);

    ({Offset centerModel, Size sizeModel, Rect rotRect}) reserve(
      String value,
      Offset anchor,
      String roleId, {
      ArchitectAnnotationRole annotationRole = ArchitectAnnotationRole.ordinary,
      FontWeight fontWeight = FontWeight.normal,
    }) {
      final measured = _measureLabel(
        value: value,
        roleId: roleId,
        annotationRole: annotationRole,
        fallbackFontSize: 12 / scale,
        color: ArchitectPaperStyle.ink,
        fontWeight: fontWeight,
      );
      final target = rotation(anchor);
      final size = Size(measured.width, measured.visualHeight);
      var center = target;
      Rect bounds() => Rect.fromCenter(
        center: center,
        width: size.width,
        height: size.height,
      ).inflate(pad);
      var rect = bounds();
      while (labels.any(rect.overlaps)) {
        center -= Offset(0, size.height + pad * 2);
        rect = bounds();
      }
      labels.add(rect);
      return (centerModel: unrotate(center), sizeModel: size, rotRect: rect);
    }

    final areaPosition = _areaAnchor(parcel);
    if (l10n != null) {
      reserve(
        l10n.architectSiteParcelArea(
          NumberFormat.decimalPatternDigits(
            locale: l10n.localeName,
            decimalDigits: 2,
          ).format(parcel.area),
        ),
        areaPosition,
        'siteParcelArea',
        fontWeight: FontWeight.w600,
      );
    }

    final badges = <ArchitectSiteClearanceBadge>[];
    for (final c in parcel.perpendicularClearances(building)) {
      final a = c.linePoint, b = c.buildingPoint;
      final length = c.distance;
      final perpendicular = length < 1e-8
          ? unrotate(const Offset(0, -1))
          : Offset(a.dy - b.dy, b.dx - a.dx) / length;
      final anchor = (a + b) / 2 + perpendicular * (effTick * 3);
      final signed = c.signedDistance.abs() < 1e-5 ? 0.0 : c.signedDistance;
      final text = formatLength(signed);
      final placed = reserve(
        text,
        anchor,
        'siteClearance',
        annotationRole: ArchitectAnnotationRole.axis,
        fontWeight: FontWeight.bold,
      );
      badges.add(
        ArchitectSiteClearanceBadge(
          clearance: c,
          labelText: text,
          anchorModel: anchor,
          labelCenterModel: placed.centerModel,
          sizeModel: placed.sizeModel,
          perpendicular: perpendicular,
        ),
      );
    }
    return badges;
  }

  static void paint({
    required Canvas canvas,
    required ArchitectProject project,
    required List<List<Offset>> building,
    required AppLocalizations? l10n,
    required double scale,
    required ArchitectCanvasPalette palette,
    required Rect? visibleBounds,
    List<ArchitectSiteSegment>? setbackPreview,
    bool isSelected = false,
    bool showClearances = true,
    bool showArea = true,
  }) {
    final parcel = project.activeStorey.siteParcel;
    if (parcel == null) return;
    final scope = ArchitectTextScope.current!;
    final paperFactor = scope.denominator / 1000;
    double pen(double millimetres, double pixels) =>
        scope.publication ? millimetres * paperFactor : pixels / scale;
    final ink = palette.foreground(ArchitectPaperStyle.ink);

    architectDrawingSources(canvas, const [], 'siteParcelBoundary');
    final parcelPath = Path()..addPolygon(parcel.vertices, true);
    if (isSelected && !scope.publication) {
      canvas.drawPath(
        parcelPath,
        Paint()
          ..color = const Color(0xFF00E5FF).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = pen(.50, 7.0),
      );
    }
    canvas.drawPath(
      parcelPath,
      Paint()
        ..color = isSelected && !scope.publication
            ? const Color(0xFF00BCD4)
            : ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = pen(.50, 2.8),
    );

    _paintSetbacks(
      canvas: canvas,
      setbackSegments: setbackPreview ?? parcel.trimmedSetbacks,
      scale: scale,
      palette: palette,
      visibleBounds: visibleBounds,
      paperFactor: scope.publication ? paperFactor : null,
    );

    if (!showArea && !showClearances) return;
    final labels = <Rect>[];
    final rotate = scope.viewRotationRad;
    Offset rotation(Offset p) => BimTransform2D.rotate(p, Offset.zero, rotate);
    Offset unrotate(Offset p) => BimTransform2D.rotate(p, Offset.zero, -rotate);
    final tick = pen(.9, 4);
    final dimension = Paint()
      ..color = palette.foreground(ArchitectPaperStyle.rule)
      ..strokeWidth = pen(.18, 1);
    final violation = Paint()
      ..color = palette.foreground(const Color(0xFFC62828))
      ..strokeWidth = dimension.strokeWidth;

    void label(
      String value,
      Offset anchor,
      String role, {
      ArchitectAnnotationRole annotationRole = ArchitectAnnotationRole.ordinary,
      FontWeight fontWeight = FontWeight.normal,
      Color? color,
      Paint? leaderPaint,
    }) {
      final textColor = color ?? ink;
      final measured = _measureLabel(
        value: value,
        roleId: role,
        annotationRole: annotationRole,
        fallbackFontSize: 12 / scale,
        color: textColor,
        fontWeight: fontWeight,
      );
      final target = rotation(anchor);
      final size = Size(measured.width, measured.visualHeight);
      final pad = tick / 3;
      var center = target;
      Rect bounds() => Rect.fromCenter(
        center: center,
        width: size.width,
        height: size.height,
      ).inflate(pad);
      var rect = bounds();
      while (labels.any(rect.overlaps)) {
        center -= Offset(0, size.height + pad * 2);
        rect = bounds();
      }
      labels.add(rect);
      architectDrawingSources(canvas, const [], role);
      if (center != target) {
        canvas.drawLine(
          anchor,
          unrotate(rect.bottomCenter),
          leaderPaint ?? dimension,
        );
      }
      canvas.save();
      canvas.translate(unrotate(center).dx, unrotate(center).dy);
      canvas.rotate(-rotate);
      architectDrawKnockout(
        canvas,
        Path()..addRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.width + pad * 2,
            height: size.height + pad * 2,
          ),
        ),
        scope.publication ? ArchitectPaperStyle.paper : palette.background,
      );
      measured.painter.paint(
        canvas,
        Offset(-measured.width / 2, -measured.glyphCenterY),
      );
      canvas.restore();
    }

    final areaPosition = _areaAnchor(parcel);
    if (showArea && l10n != null) {
      label(
        l10n.architectSiteParcelArea(
          NumberFormat.decimalPatternDigits(
            locale: l10n.localeName,
            decimalDigits: 2,
          ).format(parcel.area),
        ),
        areaPosition,
        'siteParcelArea',
        fontWeight: FontWeight.w600,
      );
    }
    if (!showClearances) return;
    final clearances = layoutClearances(
      parcel: parcel,
      building: building,
      formatLength: scope.length,
      l10n: l10n,
      scale: scale,
      viewRotationRad: rotate,
      tick: tick,
    );
    for (final badge in clearances) {
      final c = badge.clearance;
      final a = c.linePoint, b = c.buildingPoint;
      if (visibleBounds != null &&
          BimLineGeometry.visibleSegment(
                a,
                b,
                visibleBounds.inflate(50 / scale),
              ) ==
              null &&
          !visibleBounds.contains(a)) {
        continue;
      }
      final length = c.distance;
      final perpendicular = badge.perpendicular;
      final isOutside = badge.isOutside;
      final linePaint = isOutside ? violation : dimension;
      architectDrawingSources(canvas, const [], 'siteClearance');
      if (length < 1e-8) {
        canvas.drawCircle(a, tick / 2, linePaint);
      } else {
        canvas.drawLine(a, b, linePaint);
        for (final p in [a, b]) {
          canvas.drawLine(
            p - perpendicular * tick,
            p + perpendicular * tick,
            linePaint,
          );
        }
      }
      label(
        badge.labelText,
        badge.anchorModel,
        'siteClearance',
        annotationRole: ArchitectAnnotationRole.axis,
        fontWeight: FontWeight.bold,
        color: isOutside ? violation.color : ink,
        leaderPaint: linePaint,
      );
    }
    if (l10n != null && parcel.buildingOutside(building)) {
      label(
        l10n.architectSiteBuildingOutside,
        areaPosition + unrotate(Offset(0, tick * 5)),
        'siteClearance',
        fontWeight: FontWeight.w600,
      );
    }
  }

  static void _paintSetbacks({
    required Canvas canvas,
    required List<ArchitectSiteSegment> setbackSegments,
    required double scale,
    required ArchitectCanvasPalette palette,
    required Rect? visibleBounds,
    double? paperFactor,
  }) {
    double pen(double millimetres, double pixels) =>
        paperFactor == null ? pixels / scale : millimetres * paperFactor;
    architectDrawingSources(canvas, const [], 'siteSetback');
    final red = Paint()
      ..color = palette.foreground(const Color(0xFFC62828))
      ..style = PaintingStyle.stroke
      ..strokeWidth = pen(.25, 1.5);
    final dash = pen(3, 9), gap = pen(1.5, 4);
    final period = dash + gap;
    if (canvas is ArchitectVectorCanvas && visibleBounds == null) {
      final setbackPath = Path();
      Offset? prev;
      for (final (a, b) in setbackSegments) {
        if ((b - a).distance < 1e-8) continue;
        if (prev == null || (a - prev).distance > 1e-6) {
          setbackPath.moveTo(a.dx, a.dy);
        }
        setbackPath.lineTo(b.dx, b.dy);
        prev = b;
      }
      architectDrawStyledPath(
        canvas,
        setbackPath,
        red,
        lineType: 'DASHED',
        dashPattern: [dash, gap],
      );
    } else {
      Offset? previousEnd;
      var phase = 0.0;
      for (final (a, b) in setbackSegments) {
        final length = (b - a).distance;
        if (length < 1e-8) continue;
        if (previousEnd == null || (a - previousEnd).distance > 1e-6) {
          phase = 0;
        }
        final startPhase = phase;
        phase = (phase + length) % period;
        previousEnd = b;
        final direction = (b - a) / length;
        final clipped = visibleBounds == null
            ? (a, b)
            : BimLineGeometry.visibleSegment(a, b, visibleBounds.inflate(dash));
        if (clipped == null) continue;
        final first =
            (((clipped.$1 - a).distance + startPhase) / period).floor() *
                period -
            startPhase;
        final last = (clipped.$2 - a).distance;
        for (var d = first; d < last; d += period) {
          final from = math.max(0.0, d);
          final to = math.min(d + dash, length);
          if (to <= from) continue;
          canvas.drawLine(a + direction * from, a + direction * to, red);
        }
      }
    }
  }

  static Offset _areaAnchor(ArchitectSiteParcel parcel) {
    final center = (Path()..addPolygon(parcel.vertices, true))
        .getBounds()
        .center;
    if (parcel.contains(center)) return center;
    // An inward probe at an edge midpoint gives a label anchor even for an
    // L-shaped parcel whose bounding-box centre falls outside.
    for (var i = 0; i < parcel.vertices.length; i++) {
      final (a, b) = parcel.side(i);
      final normal = -BimPolygonGeometry.normal(parcel.vertices, i);
      final anchor = (a + b) / 2 + normal * math.min(.2, (b - a).distance / 20);
      if (parcel.contains(anchor)) return anchor;
    }
    return parcel.vertices.first;
  }
}

/// The committed site setback lines drawn over floor geometry as drafting guides.
class ArchitectPlanSetbackPainter extends CustomPainter {
  final ArchitectSiteParcel parcel;
  final BimViewportController viewport;
  final ArchitectCanvasPalette palette;

  ArchitectPlanSetbackPainter({
    required this.parcel,
    required this.viewport,
    required this.palette,
  }) : super(repaint: viewport);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    viewport.applyToCanvas(canvas);
    ArchitectSiteParcelPainter._paintSetbacks(
      canvas: canvas,
      setbackSegments: parcel.trimmedSetbacks,
      scale: viewport.scale,
      palette: palette,
      visibleBounds: viewport.visibleRect,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ArchitectPlanSetbackPainter oldDelegate) =>
      parcel != oldDelegate.parcel ||
      viewport != oldDelegate.viewport ||
      palette.isDark != oldDelegate.palette.isDark;
}
