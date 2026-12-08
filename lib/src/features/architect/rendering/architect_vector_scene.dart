import '../models/architect_level_format.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/architect_document.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../../bim_editing/properties/bim_distance_unit.dart';

bool architectUsesChineseFont(String value) => value.runes.any(
  (code) =>
      (code >= 0x3000 && code <= 0x30ff) ||
      (code >= 0x3400 && code <= 0x9fff) ||
      (code >= 0xf900 && code <= 0xfaff) ||
      (code >= 0xff00 && code <= 0xffef) ||
      (code >= 0x20000 && code <= 0x323af),
);

/// One synchronous publication scope, never a mutable global rendering setting.
class ArchitectTextScope {
  static final _key = Object();
  static ArchitectTextScope? get current =>
      Zone.current[_key] as ArchitectTextScope?;
  final ArchitectDocument document;
  final String view;
  final int denominator;
  final double renderScale;
  final BimDistanceUnit units;
  final int decimals;
  final BimDistanceUnit levelUnits;
  final int levelDecimals;
  final bool publication;
  final Map<String, double> placementTextMm;
  /// Active clockwise rotation (radians) of the enclosing viewport or sheet
  /// placement. Used to counter-rotate view-upright BIM labels and keep
  /// line-aligned dimensions ISO-readable.
  final double viewRotationRad;
  const ArchitectTextScope(
    this.document,
    this.view,
    this.denominator,
    this.renderScale, {
    this.units = BimDistanceUnit.meters,
    this.decimals = 2,
    this.levelUnits = BimDistanceUnit.meters,
    this.levelDecimals = 2,
    this.publication = false,
    this.placementTextMm = const {},
    this.viewRotationRad = 0.0,
  });
  T run<T>(T Function() body) => runZoned(body, zoneValues: {_key: this});
  double height(String id, ArchitectAnnotationRole role) {
    final mm = document.textMm(
      view,
      id,
      role,
      denominator,
      placementMm: placementTextMm,
    );
    return ArchitectDrawingScale(denominator).paperToModel(mm);
  }
  String length(double metres) =>
      BimDistanceUnit.trimZeros(units.format(metres, decimals: decimals));
  String level(double metres, {BimDistanceUnit? units, int? decimals}) =>
      formatArchitectLevel(
        metres,
        units: units ?? levelUnits,
        decimals: decimals ?? levelDecimals,
      );
  double fontSize(String id, ArchitectAnnotationRole role) =>
      height(id, role) / ArchitectDrawingScale.fontCapRatio;
  String number(double metres) =>
      BimDistanceUnit.trimZeros(units.toUnit(metres).toStringAsFixed(decimals));
  String area(double squareMetres) =>
      units.formatArea(squareMetres, decimals: decimals);
}

InlineSpan? _styleSpan(
  InlineSpan? span,
  String? id,
  ArchitectAnnotationRole role,
  double? modelScale,
) {
  final scope = ArchitectTextScope.current;
  if (scope == null || span is! TextSpan) return span;
  if (span is ArchitectAnnotationSpan) role = span.role;
  final original = span.style ?? const TextStyle();
  if (id == null && !scope.publication) {
    return TextSpan(
      text: span.text,
      style: original.copyWith(fontFamily: 'ArchitectNoto'),
      children: span.children
          ?.map((e) => _styleSpan(e, id, role, modelScale)!)
          .toList(),
    );
  }
  final size =
      scope.fontSize(id ?? '', role) /
      (modelScale ??
          ((original.fontSize ?? 12) < 1 ? 1 : 1 / scope.renderScale));
  return ArchitectAnnotationSpan(
    role: role,
    text: span.text,
    style: original.copyWith(fontFamily: 'ArchitectNoto', fontSize: size),
    children: span.children
        ?.map((e) => _styleSpan(e, id, role, modelScale)!)
        .toList(),
  );
}

class ArchitectAnnotationSpan extends TextSpan {
  final ArchitectAnnotationRole role;
  const ArchitectAnnotationSpan({
    required this.role,
    super.text,
    super.style,
    super.children,
  });
}

/// Text remains real text in PDF; the same measured lines are used on screen.
class ArchitectTextPainter {
  final String? elementId;
  final ArchitectAnnotationRole role;
  late final TextPainter _inner;
  late final InlineSpan? text;
  late final double _normalization;
  ArchitectTextPainter({
    InlineSpan? text,
    TextAlign textAlign = TextAlign.start,
    TextDirection? textDirection,
    int? maxLines,
    String? ellipsis,
    TextWidthBasis textWidthBasis = TextWidthBasis.parent,
    TextHeightBehavior? textHeightBehavior,
    StrutStyle? strutStyle,
    Locale? locale,
    this.elementId,
    this.role = ArchitectAnnotationRole.ordinary,
    double? modelScale,
  }) {
    this.text = _styleSpan(text, elementId, role, modelScale);
    double minimum(InlineSpan? span) {
      if (span is! TextSpan) return 12;
      var value = span.style?.fontSize ?? 12;
      for (final child in span.children ?? <InlineSpan>[]) {
        value = math.min(value, minimum(child));
      }
      return value;
    }

    _normalization = minimum(this.text) < 1 ? 1000 : 1;
    InlineSpan? normalized(InlineSpan? span) {
      if (span is! TextSpan) return span;
      final style = span.style;
      return TextSpan(
        text: span.text,
        style: style?.copyWith(
          fontSize: style.fontSize == null
              ? null
              : style.fontSize! * _normalization,
        ),
        children: span.children?.map((e) => normalized(e)!).toList(),
      );
    }

    _inner = TextPainter(
      text: normalized(this.text),
      textAlign: textAlign,
      textDirection: textDirection,
      maxLines: maxLines,
      ellipsis: ellipsis,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      strutStyle: strutStyle,
      locale: locale,
    );
  }
  double get width => _inner.width / _normalization;
  double get height => _inner.height / _normalization;
  Size get size => Size(width, height);
  void layout({double minWidth = 0, double maxWidth = double.infinity}) =>
      _inner.layout(
        minWidth: minWidth * _normalization,
        maxWidth: maxWidth * _normalization,
      );
  TextRange getLineBoundary(TextPosition position) =>
      _inner.getLineBoundary(position);
  List<ui.LineMetrics> computeLineMetrics() => _inner
      .computeLineMetrics()
      .map(
        (m) => ui.LineMetrics(
          hardBreak: m.hardBreak,
          ascent: m.ascent / _normalization,
          descent: m.descent / _normalization,
          unscaledAscent: m.unscaledAscent / _normalization,
          height: m.height / _normalization,
          width: m.width / _normalization,
          left: m.left / _normalization,
          baseline: m.baseline / _normalization,
          lineNumber: m.lineNumber,
        ),
      )
      .toList();
  void paint(Canvas canvas, Offset offset, {Offset? cadCenter}) {
    if (canvas is ArchitectVectorCanvas) {
      final plain = text?.toPlainText() ?? '';
      final lines = computeLineMetrics();
      var start = 0;
      for (final line in lines) {
        final boundary = getLineBoundary(TextPosition(offset: start));
        final end = boundary.end.clamp(start, plain.length);
        final value = plain.substring(start, end).replaceAll('\n', '');
        final span = text?.getSpanForPosition(TextPosition(offset: start));
        final style = span is TextSpan
            ? span.style ?? const TextStyle()
            : const TextStyle();
        if (value.isNotEmpty) {
          canvas.text(
            value,
            offset + Offset(line.left, line.baseline - line.ascent),
            style,
            elementId,
            span is ArchitectAnnotationSpan ? span.role : role,
            cadCenter: lines.length == 1 ? cadCenter : null,
          );
        }
        start = end;
        if (start < plain.length && plain[start] == '\n') start++;
      }
    } else {
      canvas.save();
      canvas.scale(1 / _normalization);
      _inner.paint(canvas, offset * _normalization);
      canvas.restore();
    }
  }
}

sealed class ArchitectVectorOp {
  final Path? clip;
  final Set<String> sources;
  final String role;
  final String? blockTag;
  const ArchitectVectorOp(this.clip, this.sources, this.role, {this.blockTag});
  Rect get bounds;
  void paint(Canvas canvas);
}

class ArchitectVectorPath extends ArchitectVectorOp {
  final Path path;
  final Color color;
  final double width;
  final bool fill;
  final bool knockout;
  final (Offset, double)? circle;
  final ({Offset center, double radius, double startAngle, double sweepAngle})?
  arc;
  final String? lineType;
  final List<double>? dashPattern;
  final StrokeJoin strokeJoin;
  final StrokeCap strokeCap;
  final double strokeMiterLimit;
  ArchitectVectorPath(
    this.path,
    this.color,
    this.width,
    this.fill,
    super.clip,
    super.sources,
    super.role, {
    super.blockTag,
    this.knockout = false,
    this.circle,
    this.arc,
    this.lineType,
    this.dashPattern,
    this.strokeJoin = StrokeJoin.miter,
    this.strokeCap = StrokeCap.butt,
    this.strokeMiterLimit = 4.0,
  });
  @override
  late final Rect bounds = _measureBounds();
  Rect _measureBounds() {
    final bounds = path.getBounds().inflate(fill ? 0 : width / 2);
    if (clip == null) return bounds;
    final region = clip!.getBounds();
    return bounds.overlaps(region)
        ? bounds.intersect(region)
        : region.topLeft & Size.zero;
  }

  @override
  void paint(Canvas canvas) {
    if (knockout) {
      architectDrawKnockout(canvas, path, color);
      return;
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeJoin = strokeJoin
      ..strokeCap = strokeCap
      ..strokeMiterLimit = strokeMiterLimit;
    if (circle case (final center, final radius)) {
      canvas.drawCircle(center, radius, paint);
    } else if (!fill && dashPattern != null && dashPattern!.isNotEmpty) {
      canvas.drawPath(architectDashPath(path, dashPattern!), paint);
    } else {
      canvas.drawPath(path, paint);
    }
  }
}

const int _maxScreenDashCycles = 8192;

Rect? _visibleClipBounds(Canvas canvas, double strokeWidth) {
  final clip = canvas.getLocalClipBounds();
  if (!clip.isFinite || clip.isEmpty) return null;
  final pad = strokeWidth.isFinite && strokeWidth > 0 ? strokeWidth : 0.0;
  return pad > 0 ? clip.inflate(pad) : clip;
}

/// Expands a continuous [path] according to alternating dash/gap [pattern]
/// lengths for screen and PDF rendering while keeping the underlying geometry
/// unsplit for CAD export. When [visibleBounds] is given, only visible segments
/// are expanded while preserving the contour dash phase.
Path architectDashPath(
  Path path,
  List<double> pattern, {
  Rect? visibleBounds,
}) {
  final valid = [for (final v in pattern) if (v.isFinite && v > 1e-6) v];
  if (valid.length < 2) return path;
  final period = valid.fold<double>(0.0, (a, b) => a + b);
  if (period <= 1e-12) return path;
  final out = Path();
  for (final metric in path.computeMetrics()) {
    if (metric.length <= 1e-9) continue;
    final ranges = BimLineGeometry.visibleMetricRanges(metric, visibleBounds);
    for (final (from, to) in ranges) {
      if (to <= from) continue;
      if (visibleBounds != null && (to - from) / period > _maxScreenDashCycles) {
        out.addPath(metric.extractPath(from, to), Offset.zero);
        continue;
      }
      var (:index, :remaining) = BimLineGeometry.dashPhaseAt(from, valid);
      var cursor = from;
      while (cursor < to) {
        final span = remaining > 0 ? remaining : valid[index];
        final next = math.min(cursor + span, to);
        if (index.isEven && next > cursor) {
          out.addPath(metric.extractPath(cursor, next), Offset.zero);
        }
        cursor = next;
        remaining = 0;
        index = (index + 1) % valid.length;
      }
    }
  }
  return out;
}

class ArchitectVectorText extends ArchitectVectorOp {
  final String text;
  final Offset position;
  final double size, rotation;
  final Color color;
  final FontWeight weight;
  final FontStyle fontStyle;
  final TextDecoration decoration;
  final Offset? cadCenter;
  ArchitectVectorText(
    this.text,
    this.position,
    this.size,
    this.rotation,
    this.color,
    this.weight,
    super.clip,
    super.sources,
    super.role, {
    super.blockTag,
    this.fontStyle = FontStyle.normal,
    this.decoration = TextDecoration.none,
    this.cadCenter,
  });
  TextPainter? _painter;
  Size? _measuredSize;
  int _layoutCount = 0;
  // Lay out sub-millimetre text at a stable size before painting onto the sheet.
  double get _layoutScale => size < 1 ? 1000 : 1;
  late final double baseline =
      (painter.computeLineMetrics().firstOrNull?.baseline ?? 0) / _layoutScale;

  @visibleForTesting
  int get debugLayoutCount => _layoutCount;
  TextPainter get painter {
    if (_painter != null) return _painter!;
    _layoutCount++;
    final result = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: architectUsesChineseFont(text)
              ? 'ArchitectNotoSC'
              : 'ArchitectNoto',
          fontSize: size * _layoutScale,
          color: color,
          fontWeight: weight,
          fontStyle: fontStyle,
          decoration: decoration,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _measuredSize ??= result.size / _layoutScale;
    return _painter = result;
  }

  void releasePainter() {
    _painter?.dispose();
    _painter = null;
  }

  @override
  late final Rect bounds = _measureBounds();
  Rect _measureBounds() {
    final measured = _measuredSize ?? painter.size / _layoutScale;
    final transform = Matrix4.identity()
      ..translateByDouble(position.dx, position.dy, 0, 1)
      ..rotateZ(rotation);
    return MatrixUtils.transformRect(transform, Offset.zero & measured);
  }

  @override
  void paint(Canvas canvas) {
    if (canvas is ArchitectVectorCanvas) {
      final delta = cadCenter == null ? null : cadCenter! - position;
      final c = math.cos(rotation), s = math.sin(rotation);
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(rotation);
      canvas.text(
        text,
        Offset.zero,
        TextStyle(
          fontSize: size,
          color: color,
          fontWeight: weight,
          fontStyle: fontStyle,
          decoration: decoration,
        ),
        sources.length == 1 ? sources.first : null,
        ArchitectAnnotationRole.values.firstWhere(
          (e) => e.name == role,
          orElse: () => ArchitectAnnotationRole.ordinary,
        ),
        cadCenter: delta == null
            ? null
            : Offset(c * delta.dx + s * delta.dy, c * delta.dy - s * delta.dx),
      );
      canvas.restore();
      return;
    }
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(rotation);
    canvas.scale(1 / _layoutScale);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
  }
}

class ArchitectVectorScene {
  static final _bounds = Expando<Rect>();
  final List<ArchitectVectorOp> operations;
  final int denominator;
  const ArchitectVectorScene(this.operations, this.denominator);
  Rect get bounds => _bounds[this] ??= _measureBounds();
  Rect _measureBounds() {
    Rect? result;
    for (final op in operations) {
      result = result?.expandToInclude(op.bounds) ?? op.bounds;
    }
    return result ?? const Rect.fromLTWH(0, 0, 10, 10);
  }

  /// Publication/export still consumes semantic vector operations. The screen
  /// display cache releases only transient text layout resources after record.
  void releaseTextPainters() {
    for (final op in operations) {
      if (op is ArchitectVectorText) op.releasePainter();
    }
  }

  void paint(Canvas canvas) {
    for (final op in operations) {
      canvas.save();
      if (op.clip != null) canvas.clipPath(op.clip!);
      architectDrawingSources(canvas, op.sources, op.role);
      op.paint(canvas);
      canvas.restore();
    }
  }
}

/// Records the existing boolean-clean drafting paths, without rasterizing them.
/// Every operation keeps its clipping and source provenance for future edits.
class ArchitectVectorCanvas implements Canvas {
  final List<ArchitectVectorOp> operations = [];
  final Set<String> sourceIds;
  Set<String>? _owners;
  String? _role;
  String? _blockTag;
  void sources(Set<String> owners, String role, {String? blockTag}) {
    _owners = Set.unmodifiable(owners);
    _role = role;
    _blockTag = blockTag;
  }

  Matrix4 _matrix = Matrix4.identity();
  Path? _clip;
  final List<(Matrix4, Path?)> _stack = [];
  ArchitectVectorCanvas({this.sourceIds = const {}});
  double get _scale => math.sqrt(
    _matrix.entry(0, 0) * _matrix.entry(0, 0) +
        _matrix.entry(1, 0) * _matrix.entry(1, 0),
  );
  bool get _hasUniformScale {
    final sx = math.sqrt(
      _matrix.entry(0, 0) * _matrix.entry(0, 0) +
          _matrix.entry(1, 0) * _matrix.entry(1, 0),
    );
    final sy = math.sqrt(
      _matrix.entry(0, 1) * _matrix.entry(0, 1) +
          _matrix.entry(1, 1) * _matrix.entry(1, 1),
    );
    final dot =
        _matrix.entry(0, 0) * _matrix.entry(0, 1) +
        _matrix.entry(1, 0) * _matrix.entry(1, 1);
    return sx > 1e-9 &&
        (sx - sy).abs() <= 1e-4 * math.max(sx, sy) &&
        dot.abs() <= 1e-4 * sx * sy;
  }

  Offset _point(Offset p) => MatrixUtils.transformPoint(_matrix, p);
  void text(
    String text,
    Offset at,
    TextStyle style,
    String? id,
    ArchitectAnnotationRole role, {
    Offset? cadCenter,
  }) {
    operations.add(
      ArchitectVectorText(
        text,
        _point(at),
        (style.fontSize ?? 12) * _scale,
        math.atan2(_matrix.entry(1, 0), _matrix.entry(0, 0)),
        style.color ?? Colors.black,
        style.fontWeight ?? FontWeight.normal,
        _clip,
        id == null ? (_owners ?? sourceIds) : {id},
        (_role == 'sheet-title-block' || _role == 'door' || _role == 'window')
            ? _role!
            : role.name,
        blockTag: _blockTag,
        fontStyle: style.fontStyle ?? FontStyle.normal,
        decoration: style.decoration ?? TextDecoration.none,
        cadCenter: cadCenter == null ? null : _point(cadCenter),
      ),
    );
  }

  @override
  void drawPath(Path path, Paint paint) => _drawPath(path, paint);

  void _drawPath(
    Path path,
    Paint paint, {
    bool knockout = false,
    (Offset, double)? circle,
    ({Offset center, double radius, double startAngle, double sweepAngle})? arc,
    String? lineType,
    List<double>? dashPattern,
  }) {
    if (paint.color.a == 0) return;
    final transformed = path.transform(_matrix.storage);
    var color = paint.color;
    if (!knockout &&
        paint.style == PaintingStyle.fill &&
        _role != 'cadFill' &&
        _role != 'sheet-title-block' &&
        transformed.getBounds().size.width *
                transformed.getBounds().size.height >
            2 &&
        color.computeLuminance() < .8) {
      color = color.withValues(alpha: math.min(color.a, .08));
    }
    operations.add(
      ArchitectVectorPath(
        transformed,
        color,
        paint.strokeWidth * _scale,
        paint.style == PaintingStyle.fill,
        _clip,
        _owners ?? sourceIds,
        _role ?? paint.style.name,
        blockTag: _blockTag,
        knockout: knockout,
        circle: circle,
        arc: arc,
        lineType: lineType,
        dashPattern: dashPattern == null
            ? null
            : [for (final d in dashPattern) d * _scale],
        strokeJoin: paint.strokeJoin,
        strokeCap: paint.strokeCap,
        strokeMiterLimit: paint.strokeMiterLimit,
      ),
    );
  }

  void drawStyledPath(
    Path path,
    Paint paint, {
    required String lineType,
    List<double>? dashPattern,
  }) => _drawPath(
    path,
    paint,
    lineType: lineType,
    dashPattern: dashPattern,
  );

  void drawStyledArc(
    Rect rect,
    double startAngle,
    double sweepAngle,
    Paint paint, {
    String? lineType,
    List<double>? dashPattern,
  }) {
    final path = Path()..addArc(rect, startAngle, sweepAngle);
    _drawPath(
      path,
      paint,
      arc: _transformedArc(rect, startAngle, sweepAngle),
      lineType: lineType,
      dashPattern: dashPattern,
    );
  }

  ({Offset center, double radius, double startAngle, double sweepAngle})?
  _transformedArc(Rect rect, double startAngle, double sweepAngle) {
    if (!_hasUniformScale ||
        rect.width <= 1e-9 ||
        (rect.width - rect.height).abs() > 1e-5 * rect.width ||
        sweepAngle.abs() < 1e-6 ||
        sweepAngle.abs() >= 2 * math.pi - 1e-4) {
      return null;
    }
    final c = rect.center;
    final r = rect.width * 0.5;
    Offset pt(double a) =>
        _point(c + Offset(math.cos(a) * r, math.sin(a) * r));
    final tc = _point(c);
    final p0 = pt(startAngle);
    final pMid = pt(startAngle + sweepAngle * 0.5);
    final p1 = pt(startAngle + sweepAngle);
    final a0 = math.atan2(p0.dy - tc.dy, p0.dx - tc.dx);
    final aMid = math.atan2(pMid.dy - tc.dy, pMid.dx - tc.dx);
    final a1 = math.atan2(p1.dy - tc.dy, p1.dx - tc.dx);
    double signedDelta(double from, double to) {
      var d = (to - from) % (2 * math.pi);
      if (d > math.pi) d -= 2 * math.pi;
      if (d <= -math.pi) d += 2 * math.pi;
      return d;
    }

    final sweep = signedDelta(a0, aMid) + signedDelta(aMid, a1);
    return (
      center: tc,
      radius: r * _scale,
      startAngle: a0,
      sweepAngle: sweep,
    );
  }

  @override
  void save() => _stack.add((Matrix4.copy(_matrix), _clip));
  @override
  void restore() {
    final state = _stack.removeLast();
    _matrix = state.$1;
    _clip = state.$2;
  }

  @override
  int getSaveCount() => _stack.length + 1;
  @override
  void restoreToCount(int count) {
    while (getSaveCount() > count) {
      restore();
    }
  }

  @override
  void translate(double dx, double dy) =>
      _matrix.translateByDouble(dx, dy, 0, 1);
  @override
  void scale(double sx, [double? sy]) =>
      _matrix.scaleByDouble(sx, sy ?? sx, 1, 1);
  @override
  void rotate(double radians) => _matrix.rotateZ(radians);
  @override
  void transform(Float64List matrix4) =>
      _matrix.multiply(Matrix4.fromFloat64List(matrix4));
  @override
  Float64List getTransform() => Float64List.fromList(_matrix.storage);
  @override
  void skew(double sx, double sy) {
    final m = Matrix4.identity()
      ..setEntry(0, 1, sx)
      ..setEntry(1, 0, sy);
    _matrix.multiply(m);
  }

  @override
  void clipPath(Path path, {bool doAntiAlias = true}) {
    final p = path.transform(_matrix.storage);
    _clip = _clip == null
        ? p
        : Path.combine(PathOperation.intersect, _clip!, p);
  }

  @override
  void clipRect(
    Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) {
    final p = (Path()..addRect(rect)).transform(_matrix.storage);
    if (clipOp == ui.ClipOp.difference) {
      _clip = Path.combine(
        PathOperation.difference,
        _clip ?? (Path()..addRect(const Rect.fromLTRB(-1e6, -1e6, 1e6, 1e6))),
        p,
      );
    } else {
      _clip = _clip == null
          ? p
          : Path.combine(PathOperation.intersect, _clip!, p);
    }
  }

  @override
  void clipRRect(RRect rrect, {bool doAntiAlias = true}) =>
      clipPath(Path()..addRRect(rrect));
  @override
  Rect getLocalClipBounds() {
    final inverse = Matrix4.inverted(_matrix);
    return MatrixUtils.transformRect(inverse, getDestinationClipBounds());
  }

  @override
  Rect getDestinationClipBounds() =>
      _clip?.getBounds() ?? const Rect.fromLTRB(-1000, -1000, 1000, 1000);
  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => drawPath(
    Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy),
    Paint()
      ..color = paint.color
      ..strokeWidth = paint.strokeWidth
      ..strokeJoin = paint.strokeJoin
      ..strokeCap = paint.strokeCap
      ..strokeMiterLimit = paint.strokeMiterLimit
      ..style = PaintingStyle.stroke,
  );
  @override
  void drawRect(Rect rect, Paint paint) =>
      drawPath(Path()..addRect(rect), paint);
  @override
  void drawRRect(RRect rrect, Paint paint) =>
      drawPath(Path()..addRRect(rrect), paint);
  @override
  void drawDRRect(RRect outer, RRect inner, Paint paint) => drawPath(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(outer)
      ..addRRect(inner),
    paint,
  );
  @override
  void drawOval(Rect rect, Paint paint) =>
      drawPath(Path()..addOval(rect), paint);
  @override
  void drawCircle(Offset c, double radius, Paint paint) => _drawPath(
    Path()..addOval(Rect.fromCircle(center: c, radius: radius)),
    paint,
    circle: _hasUniformScale && paint.style == PaintingStyle.stroke
        ? (_point(c), radius * _scale)
        : null,
  );
  @override
  void drawArc(
    Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    Paint paint,
  ) {
    final path = Path();
    if (useCenter) path.moveTo(rect.center.dx, rect.center.dy);
    path.arcTo(rect, startAngle, sweepAngle, !useCenter);
    if (useCenter) path.close();
    _drawPath(
      path,
      paint,
      arc: useCenter ? null : _transformedArc(rect, startAngle, sweepAngle),
    );
  }

  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) =>
      throw StateError('Publication text must use ArchitectTextPainter');
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    'Unrecorded drawing operation: ${invocation.memberName}',
  );
}

void architectDrawingSources(
  Canvas canvas,
  Iterable<String> ids,
  String role, {
  String? blockTag,
}) {
  if (canvas is ArchitectVectorCanvas) {
    canvas.sources(ids.toSet(), role, blockTag: blockTag);
  }
}

/// A background mask is painted on paper and removes covered geometry in CAD.
void architectDrawKnockout(Canvas canvas, Path path, Color color) {
  final paint = Paint()
    ..color = ArchitectTextScope.current?.publication == true
        ? Colors.white
        : color;
  if (canvas is ArchitectVectorCanvas) {
    canvas._drawPath(path, paint, knockout: true);
  } else {
    canvas.drawPath(path, paint);
  }
}

/// Records an unbroken path with CAD linetype metadata when publishing to
/// [ArchitectVectorCanvas], while drawing real dashes on standard [Canvas].
void architectDrawStyledPath(
  Canvas canvas,
  Path path,
  Paint paint, {
  required String lineType,
  required List<double> dashPattern,
}) {
  if (canvas is ArchitectVectorCanvas) {
    canvas.drawStyledPath(
      path,
      paint,
      lineType: lineType,
      dashPattern: dashPattern,
    );
  } else {
    canvas.drawPath(
      architectDashPath(
        path,
        dashPattern,
        visibleBounds: _visibleClipBounds(canvas, paint.strokeWidth),
      ),
      paint,
    );
  }
}

/// Records an unbroken circular arc with CAD linetype metadata when publishing
/// to [ArchitectVectorCanvas], while drawing real dashes on standard [Canvas].
void architectDrawStyledArc(
  Canvas canvas,
  Rect rect,
  double startAngle,
  double sweepAngle,
  Paint paint, {
  required String lineType,
  required List<double> dashPattern,
}) {
  if (canvas is ArchitectVectorCanvas) {
    canvas.drawStyledArc(
      rect,
      startAngle,
      sweepAngle,
      paint,
      lineType: lineType,
      dashPattern: dashPattern,
    );
  } else {
    final visibleBounds = _visibleClipBounds(canvas, paint.strokeWidth);
    if (visibleBounds != null &&
        !rect.inflate(paint.strokeWidth).overlaps(visibleBounds)) {
      return;
    }
    final path = Path()..addArc(rect, startAngle, sweepAngle);
    canvas.drawPath(
      architectDashPath(path, dashPattern, visibleBounds: visibleBounds),
      paint,
    );
  }
}
