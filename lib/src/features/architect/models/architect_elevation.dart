import 'architect_view_drawing.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'architect_section.dart';

enum ArchitectCompassDirection {
  north,
  northEast,
  east,
  southEast,
  south,
  southWest,
  west,
  northWest,
}

enum ArchitectNorthTemplate { compass, arrow, diamond }

/// Clockwise radians from plan-up (-Y). The building coordinates never rotate.
class ArchitectNorthSymbol {
  static const id = 'north';
  static const minScale = .1;
  static const maxScale = 10.0;
  final Offset position;
  final double angle;
  final ArchitectNorthTemplate template;
  final double scale;
  const ArchitectNorthSymbol({
    required this.position,
    this.angle = 0,
    this.template = ArchitectNorthTemplate.compass,
    this.scale = 1,
  });
  Offset get direction => Offset(math.sin(angle), -math.cos(angle));

  ArchitectNorthSymbol copyWith({
    Offset? position,
    double? angle,
    ArchitectNorthTemplate? template,
    double? scale,
  }) => ArchitectNorthSymbol(
    position: position ?? this.position,
    angle: angle ?? this.angle,
    template: template ?? this.template,
    scale: scale ?? this.scale,
  );

  Map<String, dynamic> toJson() => {
    'position': sectionPointJson(position),
    'angle': angle,
    if (template != ArchitectNorthTemplate.compass) 'template': template.name,
    if (scale != 1) 'scale': scale,
  };
  factory ArchitectNorthSymbol.fromJson(Map<String, dynamic> json) {
    final size = json['scale'];
    return ArchitectNorthSymbol(
      position: sectionPoint(json['position'] as Map),
      angle: (json['angle'] as num?)?.toDouble() ?? 0,
      template: ArchitectNorthTemplate.values
              .where((template) => template.name == json['template'])
              .firstOrNull ??
          ArchitectNorthTemplate.compass,
      scale: size is num && size.isFinite
          ? size.clamp(minScale, maxScale).toDouble()
          : 1,
    );
  }
}

/// A finite horizontal viewing span. Positive side looks to the left of its axis
/// in model coordinates; the compass name describes the outward-facing normal.
class ArchitectElevation {
  final String id;
  final Offset start, end;
  final int viewSide;
  final double? viewDepth;
  final List<Offset> steps;
  final ArchitectViewDrawing drawing;
  /// Elevation-view coordinates: horizontal metres and positive elevation.
  final List<Offset> terrain;
  const ArchitectElevation({
    required this.id,
    required this.start,
    required this.end,
    this.viewSide = 1,
    this.viewDepth,
    this.steps = const [],
    this.drawing = const ArchitectViewDrawing(),
    this.terrain = const [],
  });
  double get length => (end - start).distance;
  Offset get axis =>
      length > 1e-9 ? (end - start) / length : const Offset(1, 0);
  Offset get centre => (start + end) / 2;
  Offset get viewDirection => Offset(-axis.dy, axis.dx) * viewSide.toDouble();
  Offset get right => axis * viewSide.toDouble();
  List<ArchitectViewSegment> get segments =>
      viewSegments(start, end, viewDirection, steps);
  ArchitectCompassDirection compassDirection(double northAngle) {
    final outward = -viewDirection;
    final bearing = math.atan2(outward.dx, -outward.dy) - northAngle;
    final sector = (bearing / (math.pi / 4)).round();
    return ArchitectCompassDirection.values[sector % 8];
  }

  ArchitectElevation copyWith({
    Offset? start,
    Offset? end,
    int? viewSide,
    ArchitectViewDrawing? drawing,
    double? viewDepth,
    bool clearViewDepth = false,
    List<Offset>? steps,
    List<Offset>? terrain,
  }) => ArchitectElevation(
    id: id,
    start: start ?? this.start,
    end: end ?? this.end,
    viewSide: viewSide ?? this.viewSide,
    drawing: drawing ?? this.drawing,
    viewDepth: clearViewDepth ? null : viewDepth ?? this.viewDepth,
    steps: steps ?? this.steps,
    terrain: terrain ?? this.terrain,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'start': sectionPointJson(start),
    'end': sectionPointJson(end),
    'viewSide': viewSide,
    'viewDepth': viewDepth,
    'steps': steps.map(sectionPointJson).toList(),
    'drawing': drawing.toJson(),
    'terrain': terrain.map(sectionPointJson).toList(),
  };
  factory ArchitectElevation.fromJson(Map<String, dynamic> json) =>
      ArchitectElevation(
        id: json['id'] as String,
        start: sectionPoint(json['start'] as Map),
        end: sectionPoint(json['end'] as Map),
        viewSide: json['viewSide'] == -1 ? -1 : 1,
        viewDepth: viewDepthFromJson(json['viewDepth']),
        steps: [
          for (final p in json['steps'] as List? ?? []) sectionPoint(p as Map),
        ],
        drawing: ArchitectViewDrawing.fromJson(
          Map<String, dynamic>.from(json['drawing'] as Map? ?? {}),
        ),
        terrain: [for (final p in json['terrain'] as List? ?? []) sectionPoint(p as Map)],
      );
}
