import '../../bim_editing/properties/bim_distance_unit.dart';
import 'architect_level_format.dart';
export 'architect_level_format.dart';
import 'architect_contour.dart';
import 'architect_line_style.dart';
import 'architect_hatch_pattern.dart';
import 'architect_drawing_color.dart';
import 'architect_wall_arc.dart';
import 'architect_surface_texture.dart';
export 'architect_wall_arc.dart';
// === SECTION: ARCHITECTURAL ELEMENT MODELS ===
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'architect_stair_design.dart';
export 'architect_stair_design.dart';

// ============================================================================
// MASTER ARCHITECT ELEMENTS LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_elements.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-MODELS]  [TAG:ARCH_ELEMENT_ARCHITEC] Declarations: `ArchitectVisualState`, `FenestrationElevationDetail`,
// [SEC-02-MODELS]  [TAG:ARCH_ELEMENT_ARCHITEC_2] Declarations: `ArchitectStair`, `ArchitectDimensionAnchor`, `Archite
// [SEC-03-MODELS]  [TAG:ARCH_ELEMENT_ARCHITEC_3] Declarations: `ArchitectElevationMarker`, `ArchitectLineEndCap`, `Ro
// [SEC-04-ARCHITEC] [TAG:ARCH_ELEMENT_ARCHITEC_4] Declarations: `ArchitectCadPrimitive`
// ============================================================================


// ===========================================================================
// 0. CUT DISPLAY MODE (PLAN CUT PLANE / СРЯЗВАЩА РАВНИНА)
// ===========================================================================

// === SECTION: [SEC-01-MODELS] CLASSES & HELPERS (ArchitectVisualState) ===
// --- SUBSECTION: [TAG:ARCH_ELEMENT_ARCHITEC] Declarations: `ArchitectVisualState`, `FenestrationElevationDetail`, `ArchitectCutDisplayMode`, `ArchitectBeam` (+3 more) ---
/// Three canonical representation states for every visual architectural element.
enum ArchitectVisualState {
  /// 2D Floor Plan representation (orthographic top-down symbolic CAD view).
  plan,

  /// 2D Detailed Section & Elevation representation (print-ready cut + projection without 3D clutter).
  section,

  /// Full 3D solid mesh representation for interactive 3D viewport.
  model3D,
}

/// Level of detail for fenestration (windows and doors) in 3D and 2D section/elevation views.
enum FenestrationElevationDetail {
  /// Full 3D model with 5-chamber depth, rubber gaskets, and 3D hardware hinges/handles.
  full3D,

  /// Clean print-ready 2D elevation/section projection (frame, sash, mullions, glass, casing) without 3D hinges or gaskets.
  clean2D,

  /// Simplified outer frame contour only (for oblique/foreshortened views with visible width 10..40 cm).
  outerContourOnly,

  /// Completely suppressed (for cut openings in background view or extreme oblique slivers < 10 cm).
  hidden,
}

/// Defines how an architectural element is displayed relative to the floor plan cut plane.
enum ArchitectCutDisplayMode {
  /// Automatically determined by whether the floor cut plane intersects the element's height range.
  /// Parapets (< 1.50m or typed as parapet) automatically display in projection (uncut).
  auto,

  /// Always displayed in projection (uncut) with a medium/thin contour line (ideal for parapets).
  projected,

  /// Always displayed as cut with heavy core border and thin insulation outline.
  cut,

  /// Displayed as overhead element (above cut plane, e.g. with dashed line).
  overhead;

  static ArchitectCutDisplayMode fromName(String? name) {
    return ArchitectCutDisplayMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => ArchitectCutDisplayMode.auto,
    );
  }
}

// ===========================================================================
// 1. ARCHITECTURAL BEAM / LINTEL
// ===========================================================================

class ArchitectBeam {
  final String id;
  final Offset startPoint;
  final Offset endPoint;
  final double width; // in meters (default 0.25 m = 25 cm)
  final double depth; // in meters (default 0.50 m = 50 cm)
  final double
  baseOffset; // in meters relative to storey elevation (default 2.20 m)
  final double
  slopeDegrees; // longitudinal slope from start to end in degrees (+ rises)
  final ArchitectCutDisplayMode cutDisplayMode;
  final String label;

  const ArchitectBeam({
    required this.id,
    required this.startPoint,
    required this.endPoint,
    this.width = 0.25,
    this.depth = 0.50,
    this.baseOffset = 2.20,
    this.slopeDegrees = 0.0,
    this.cutDisplayMode = ArchitectCutDisplayMode.auto,
    this.label = 'B 25/50',
  });

  double get slopeRadians => slopeDegrees * math.pi / 180.0;

  double get elevationRise => length * math.tan(slopeRadians);

  double get endBaseOffset => baseOffset + elevationRise;

  /// Vertical plumb cut depth preserving perpendicular section thickness [depth].
  double get verticalDepth {
    final c = math.cos(slopeRadians).abs();
    return c > 1e-4 ? depth / c : depth;
  }

  /// True 3D centerline length along the sloped beam axis.
  double get slopedLength {
    final c = math.cos(slopeRadians).abs();
    return c > 1e-4 ? length / c : length;
  }

  double get minBottomOffset => math.min(baseOffset, endBaseOffset);

  double get maxTopOffset => math.max(baseOffset, endBaseOffset) + verticalDepth;

  bool isCutAt(double storeyCutPlane) {
    return switch (cutDisplayMode) {
      ArchitectCutDisplayMode.cut => true,
      ArchitectCutDisplayMode.projected => false,
      ArchitectCutDisplayMode.overhead => false,
      ArchitectCutDisplayMode.auto =>
        minBottomOffset <= storeyCutPlane && storeyCutPlane <= maxTopOffset,
    };
  }

  bool isOverheadAt(double storeyCutPlane) {
    return switch (cutDisplayMode) {
      ArchitectCutDisplayMode.overhead => true,
      ArchitectCutDisplayMode.auto => minBottomOffset > storeyCutPlane,
      _ => false,
    };
  }

  double get length => (endPoint - startPoint).distance;

  Offset get unitVector {
    final len = length;
    if (len < 1e-4) return const Offset(1, 0);
    return (endPoint - startPoint) / len;
  }

  Offset get normalVector {
    final u = unitVector;
    return Offset(-u.dy, u.dx);
  }

  List<Offset> get polygonCorners {
    final n = normalVector * (width / 2.0);
    return [startPoint - n, endPoint - n, endPoint + n, startPoint + n];
  }

  ArchitectBeam copyWith({
    String? id,
    Offset? startPoint,
    Offset? endPoint,
    double? width,
    double? depth,
    double? baseOffset,
    double? slopeDegrees,
    ArchitectCutDisplayMode? cutDisplayMode,
    String? label,
  }) => ArchitectBeam(
    id: id ?? this.id,
    startPoint: startPoint ?? this.startPoint,
    endPoint: endPoint ?? this.endPoint,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    baseOffset: baseOffset ?? this.baseOffset,
    slopeDegrees: slopeDegrees ?? this.slopeDegrees,
    cutDisplayMode: cutDisplayMode ?? this.cutDisplayMode,
    label: label ?? this.label,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'startPoint': {'x': startPoint.dx, 'y': startPoint.dy},
    'endPoint': {'x': endPoint.dx, 'y': endPoint.dy},
    'width': width,
    'depth': depth,
    'baseOffset': baseOffset,
    'slopeDegrees': slopeDegrees,
    'cutDisplayMode': cutDisplayMode.name,
    'label': label,
  };

  factory ArchitectBeam.fromJson(Map<String, dynamic> json) => ArchitectBeam(
    id: json['id'] as String,
    startPoint: Offset(
      (json['startPoint']['x'] as num).toDouble(),
      (json['startPoint']['y'] as num).toDouble(),
    ),
    endPoint: Offset(
      (json['endPoint']['x'] as num).toDouble(),
      (json['endPoint']['y'] as num).toDouble(),
    ),
    width: (json['width'] as num?)?.toDouble() ?? 0.25,
    depth: (json['depth'] as num?)?.toDouble() ?? 0.50,
    baseOffset: (json['baseOffset'] as num?)?.toDouble() ?? 2.20,
    slopeDegrees: (json['slopeDegrees'] as num?)?.toDouble() ?? 0.0,
    cutDisplayMode: ArchitectCutDisplayMode.fromName(
      json['cutDisplayMode'] as String?,
    ),
    label: json['label'] as String? ?? 'B 25/50',
  );

  bool containsPoint(Offset pt, {double tolerance = 0.15}) {
    final len = length;
    if (len < 1e-4) return (pt - startPoint).distance <= tolerance;
    final u = unitVector;
    final v = pt - startPoint;
    final dot = v.dx * u.dx + v.dy * u.dy;
    final ratio = (dot / len).clamp(0.0, 1.0);
    final proj = startPoint + u * (ratio * len);
    return (pt - proj).distance <= (width / 2.0 + tolerance);
  }
}

// ===========================================================================
// 2. ARCHITECTURAL SLAB / FLOOR
// ===========================================================================

class ArchitectSlab {
  final List<List<Offset>> holes;
  final String id;
  final List<Offset> polygon;
  final List<double>? bulges;
  final double thickness; // in meters (default 0.20 m = 20 cm)
  final String label;
  final String? assemblyId;
  /// Concrete reference used by slabs saved before finished-floor anchoring.
  final double coreTopOffset;
  /// Finished-floor offset from the storey datum at the low edge of a slope.
  final double? finishedFloorOffset;
  final double? slopeDirection; // radians; arrow points downhill
  final ArchitectSurfaceTexture surfaceTexture;

  const ArchitectSlab({
    required this.id,
    this.holes = const [],
    required this.polygon,
    this.bulges,
    this.thickness = 0.20,
    this.label = 'Slab d=20cm',
    this.assemblyId,
    this.coreTopOffset = 0,
    this.finishedFloorOffset,
    this.slopeDirection,
    this.surfaceTexture = ArchitectSurfaceTexture.standard,
  });

  List<Offset> get tessellatedPolygon => ArchitectContour.tessellate(polygon, bulges);

  double get area {
    final pts = tessellatedPolygon;
    if (pts.length < 3) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < pts.length; i++) {
      final p1 = pts[i];
      final p2 = pts[(i + 1) % pts.length];
      sum += (p1.dx * p2.dy - p2.dx * p1.dy);
    }
    return (sum.abs() / 2.0) - ArchitectContour.area(holes);
  }

  Offset get centroid {
    if (polygon.isEmpty) return Offset.zero;
    double cx = 0, cy = 0;
    for (final p in polygon) {
      cx += p.dx;
      cy += p.dy;
    }
    return Offset(cx / polygon.length, cy / polygon.length);
  }

  ArchitectSlab copyWith({
    String? id,
    List<List<Offset>>? holes,
    List<Offset>? polygon,
    List<double>? bulges,
    bool clearBulges = false,
    double? thickness,
    String? label,
    String? assemblyId,
    bool clearAssembly = false,
    double? coreTopOffset,
    double? finishedFloorOffset,
    double? slopeDirection,
    ArchitectSurfaceTexture? surfaceTexture,
  }) => ArchitectSlab(
    id: id ?? this.id,
    holes: holes ?? this.holes,
    polygon: polygon ?? this.polygon,
    bulges: clearBulges ? null : bulges ?? this.bulges,
    thickness: thickness ?? this.thickness,
    label: label ?? this.label,
    assemblyId: clearAssembly ? null : assemblyId ?? this.assemblyId,
    coreTopOffset: coreTopOffset ?? this.coreTopOffset,
    finishedFloorOffset: finishedFloorOffset ?? this.finishedFloorOffset,
    slopeDirection: slopeDirection ?? this.slopeDirection,
    surfaceTexture: surfaceTexture ?? this.surfaceTexture,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    if (holes.isNotEmpty) 'holes': ArchitectContour.write(holes),
    'polygon': polygon.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
    if (bulges != null && bulges!.any((b) => b.abs() > 1e-6)) 'bulges': bulges,
    'thickness': thickness,
    'label': label,
    'assemblyId': assemblyId,
    'coreTopOffset': coreTopOffset,
    if (finishedFloorOffset != null) 'finishedFloorOffset': finishedFloorOffset,
    'slopeDirection': slopeDirection,
    if (surfaceTexture != ArchitectSurfaceTexture.standard)
      'surfaceTexture': surfaceTexture.name,
  };

  factory ArchitectSlab.fromJson(Map<String, dynamic> json) => ArchitectSlab(
    id: json['id'] as String,
    holes: ArchitectContour.read(json['holes']),
    polygon:
        (json['polygon'] as List<dynamic>?)
            ?.map(
              (p) => Offset(
                (p['x'] as num).toDouble(),
                (p['y'] as num).toDouble(),
              ),
            )
            .toList() ??
        const [],
    bulges: (json['bulges'] as List<dynamic>?)
        ?.map((b) => (b as num).toDouble())
        .toList(),
    thickness: (json['thickness'] as num?)?.toDouble() ?? 0.20,
    label: json['label'] as String? ?? 'Slab d=20cm',
    assemblyId: json['assemblyId'] as String?,
    coreTopOffset: (json['coreTopOffset'] as num?)?.toDouble() ?? 0,
    finishedFloorOffset: (json['finishedFloorOffset'] as num?)?.toDouble(),
    slopeDirection: (json['slopeDirection'] as num?)?.toDouble(),
    surfaceTexture: ArchitectSurfaceTexture.read(json['surfaceTexture']),
  );

  bool containsPoint(Offset pt) {
    if (polygon.length < 3) return false;
    final path = ArchitectContour.path(polygon, holes, bulges: bulges);
    return path.contains(pt);
  }
}

// ===========================================================================
// 3. ARCHITECTURAL OPENING / SHAFT / VOID
// ===========================================================================

enum OpeningType { shaft, floorVoid, elevator, circular }

class ArchitectOpening {
  final String id;
  final List<Offset> boundary;
  final String label;
  final OpeningType type;
  /// True when the opening belongs to the ceiling above its owning storey.
  final bool inCeiling;

  const ArchitectOpening({
    required this.id,
    required this.boundary,
    this.label = '',
    this.type = OpeningType.shaft,
    this.inCeiling = false,
  });

  Offset get centroid {
    if (boundary.isEmpty) return Offset.zero;
    double cx = 0, cy = 0;
    for (final p in boundary) {
      cx += p.dx;
      cy += p.dy;
    }
    return Offset(cx / boundary.length, cy / boundary.length);
  }

  ArchitectOpening copyWith({
    String? id,
    List<Offset>? boundary,
    String? label,
    OpeningType? type,
    bool? inCeiling,
  }) => ArchitectOpening(
    id: id ?? this.id,
    boundary: boundary ?? this.boundary,
    label: label ?? this.label,
    type: type ?? this.type,
    inCeiling: inCeiling ?? this.inCeiling,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'boundary': boundary.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
    'label': label,
    'type': type.name,
    if (inCeiling) 'inCeiling': true,
  };

  factory ArchitectOpening.fromJson(Map<String, dynamic> json) =>
      ArchitectOpening(
        id: json['id'] as String,
        inCeiling: json['inCeiling'] == true,
        boundary:
            (json['boundary'] as List<dynamic>?)
                ?.map(
                  (p) => Offset(
                    (p['x'] as num).toDouble(),
                    (p['y'] as num).toDouble(),
                  ),
                )
                .toList() ??
            const [],
        label: json['label'] as String? ?? '',
        type: OpeningType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => OpeningType.shaft,
        ),
      );
}

// ===========================================================================
// 4. ARCHITECTURAL STAIR
// ===========================================================================

// === SECTION: [SEC-02-MODELS] CLASSES & HELPERS (ArchitectStair) ===
// --- SUBSECTION: [TAG:ARCH_ELEMENT_ARCHITEC_2] Declarations: `ArchitectStair`, `ArchitectDimensionAnchor`, `ArchitectDimensionStyle`, `ArchitectDimension` ---
class ArchitectStair {
  final String id;
  final Offset startPoint;
  final Offset endPoint;
  final double width; // flight width in meters (default 1.00 m)
  final int _stepCount;
  final bool _hasLanding;
  final ArchitectStairDesign? design;
  int get stepCount => design?.risers ?? _stepCount;
  bool get hasLanding => design == null ? _hasLanding : design!.flightCount > 1;

  const ArchitectStair({
    required this.id,
    required this.startPoint,
    required this.endPoint,
    this.width = 1.00,
    int stepCount = 16,
    bool hasLanding = false,
    this.design,
  }) : _stepCount = stepCount,
       _hasLanding = hasLanding;

  /// Placement uses the outer end of the first riser. The stored axis remains
  /// centred, so existing stairs and their editing/serialization stay stable.
  factory ArchitectStair.fromCorner({
    required String id,
    required Offset corner,
    required Offset directionPoint,
    double width = 1.00,
    int stepCount = 16,
    ArchitectStairDesign? design,
  }) {
    final delta = directionPoint - corner;
    final axis = delta.distance < .001
        ? const Offset(1, 0)
        : delta / delta.distance;
    final inward =
        Offset(-axis.dy, axis.dx) * (design?.turnLeft == true ? -1 : 1);
    final start =
        corner + inward * (width / 2) - axis * (design?.entryShift ?? 0);
    return ArchitectStair(
      id: id,
      startPoint: start,
      endPoint: start + axis * (delta.distance < .001 ? 1 : delta.distance),
      width: width,
      stepCount: stepCount,
      design: design,
    );
  }

  Offset get placementCorner =>
      startPoint +
      unitVector * (design?.entryShift ?? 0) -
      normalVector * (width / 2) * (design?.turnLeft == true ? -1 : 1);

  double get length => (endPoint - startPoint).distance;

  Offset get unitVector {
    final len = length;
    if (len < 1e-4) return const Offset(1, 0);
    return (endPoint - startPoint) / len;
  }

  Offset get normalVector {
    final u = unitVector;
    return Offset(-u.dy, u.dx);
  }

  List<Offset> get polygonCorners {
    if (design != null) {
      final bounds = plan.bounds;
      return [
        bounds.topLeft,
        bounds.topRight,
        bounds.bottomRight,
        bounds.bottomLeft,
      ];
    }
    final n = normalVector * (width / 2.0);
    return [startPoint - n, endPoint - n, endPoint + n, startPoint + n];
  }

  static final _plans = Expando<ArchitectStairPlan>();

  /// Includes the caption for framing/culling, without enlarging the pick area.
  Rect get displayBounds {
    final bounds = plan.bounds;
    if (design?.showLabel != true) return bounds.inflate(.08);
    final label = Rect.fromCenter(
      center: bounds.bottomCenter + const Offset(0, .4),
      width: 5,
      height: .8,
    );
    return bounds.inflate(.08).expandToInclude(label);
  }

  ArchitectStairPlan get plan => _plans[this] ??= design == null
      ? ArchitectStairPlan(
          [polygonCorners],
          [
            for (var i = 1; i < stepCount; i++)
              (
                startPoint +
                    unitVector * (length * i / stepCount) -
                    normalVector * width / 2,
                startPoint +
                    unitVector * (length * i / stepCount) +
                    normalVector * width / 2,
              ),
          ],
          [startPoint, endPoint],
        )
      : ArchitectStairPlan.build(
          start: startPoint,
          direction: endPoint - startPoint,
          width: width,
          design: design!,
        );

  ArchitectStair copyWith({
    String? id,
    Offset? startPoint,
    Offset? endPoint,
    double? width,
    int? stepCount,
    bool? hasLanding,
    ArchitectStairDesign? design,
  }) => ArchitectStair(
    id: id ?? this.id,
    startPoint: startPoint ?? this.startPoint,
    endPoint: endPoint ?? this.endPoint,
    width: width ?? this.width,
    stepCount: stepCount ?? this.stepCount,
    hasLanding: hasLanding ?? this.hasLanding,
    design: design ?? this.design,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'startPoint': {'x': startPoint.dx, 'y': startPoint.dy},
    'endPoint': {'x': endPoint.dx, 'y': endPoint.dy},
    'width': width,
    'stepCount': stepCount,
    'hasLanding': hasLanding,
    if (design != null) 'design': design!.toJson(),
  };

  factory ArchitectStair.fromJson(Map<String, dynamic> json) => ArchitectStair(
    id: json['id'] as String,
    startPoint: Offset(
      (json['startPoint']['x'] as num).toDouble(),
      (json['startPoint']['y'] as num).toDouble(),
    ),
    endPoint: Offset(
      (json['endPoint']['x'] as num).toDouble(),
      (json['endPoint']['y'] as num).toDouble(),
    ),
    width: (json['width'] as num?)?.toDouble() ?? 1.10,
    stepCount: (json['stepCount'] as num?)?.toInt() ?? 16,
    hasLanding: json['hasLanding'] as bool? ?? false,
    design: json['design'] is Map
        ? ArchitectStairDesign.fromJson(
            Map<String, dynamic>.from(json['design'] as Map),
          )
        : null,
  );
}

// ===========================================================================
// 5. ARCHITECTURAL DIMENSION LINE (РАЗМЕРНА ЛИНИЯ)
// ===========================================================================

/// A persistent witness point. Unattached points retain their model coordinates.
/// Attached points resolve against the element on every model transaction.
class ArchitectDimensionAnchor {
  final Offset point;
  final String? elementId;
  final String feature;
  final int index;
  final double ratio;
  final double side;
  const ArchitectDimensionAnchor({
    required this.point,
    this.elementId,
    this.feature = 'point',
    this.index = 0,
    this.ratio = 0,
    this.side = 0,
  });
  ArchitectDimensionAnchor at(Offset value) => ArchitectDimensionAnchor(
    point: value,
    elementId: elementId,
    feature: feature,
    index: index,
    ratio: ratio,
    side: side,
  );
  Map<String, dynamic> toJson() => {
    'point': {'x': point.dx, 'y': point.dy},
    'elementId': elementId,
    'feature': feature,
    'index': index,
    'ratio': ratio,
    'side': side,
  };
  factory ArchitectDimensionAnchor.fromJson(Map<String, dynamic> json) =>
      ArchitectDimensionAnchor(
        point: Offset(
          (json['point']['x'] as num).toDouble(),
          (json['point']['y'] as num).toDouble(),
        ),
        elementId: json['elementId'] as String?,
        feature: json['feature'] as String? ?? 'point',
        index: json['index'] as int? ?? 0,
        ratio: (json['ratio'] as num?)?.toDouble() ?? 0,
        side: (json['side'] as num?)?.toDouble() ?? 0,
      );
}

enum ArchitectDimensionStyle { exterior, interior, single }

class ArchitectDimension {
  final String id;
  final Offset startPoint;
  final Offset endPoint;
  final double offsetDistance; // perpendicular or radial offset in meters
  final String? customText;
  final List<ArchitectDimensionAnchor> anchors;
  final Offset? direction;
  final bool showOverall;
  final ArchitectDimensionStyle style;
  final double arcBulge;
  // Saved facade side along [normal], independent of the placed line offset.
  final bool? exteriorOnPositiveSide;

  const ArchitectDimension({
    required this.id,
    required this.startPoint,
    required this.endPoint,
    this.offsetDistance = 0.50,
    this.customText,
    this.anchors = const [],
    this.direction,
    this.showOverall = true,
    this.style = ArchitectDimensionStyle.exterior,
    this.arcBulge = 0.0,
    this.exteriorOnPositiveSide,
  });

  bool get isChain => anchors.isNotEmpty;
  double get chordLength => (endPoint - startPoint).distance;
  bool get isCurved => arcBulge.abs() > 1e-6 && chordLength > 1e-6;
  ArchitectWallArc? get arc =>
      isCurved ? ArchitectWallArc(startPoint, endPoint, arcBulge) : null;
  double get arcRadius =>
      math.max(0.02, arc!.radius - arc!.bulge.sign * offsetDistance);
  Offset arcPointAt(double ratio) {
    final a = arc!;
    final angle = a.startAngle + a.sweep * ratio;
    return a.center + Offset(math.cos(angle), math.sin(angle)) * arcRadius;
  }

  Offset get unitVector =>
      direction ??
      (chordLength > 1e-8
          ? (endPoint - startPoint) / chordLength
          : const Offset(1, 0));
  Offset get normal => Offset(-unitVector.dy, unitVector.dx);
  Offset get lineStart =>
      isCurved ? arcPointAt(0) : startPoint + normal * offsetDistance;
  Offset get lineEnd =>
      isCurved ? arcPointAt(1) : endPoint + normal * offsetDistance;

  /// Computes the signed perpendicular (or radial for curved arcs) offset
  /// corresponding to [point] in model coordinates.
  double rawOffsetForPoint(Offset point) {
    final a = arc;
    if (a != null) {
      final dist = math.max(0.02, (point - a.center).distance);
      return (a.radius - dist) * a.bulge.sign;
    }
    final delta = point - startPoint;
    return delta.dx * normal.dx + delta.dy * normal.dy;
  }

  /// Keep all associations, but measure only the inward faces of end walls.
  /// Both faces of intermediate partitions remain on the interior row.
  List<ArchitectDimensionAnchor> get measuredAnchors {
    if (style != ArchitectDimensionStyle.interior) return anchors;
    double position(ArchitectDimensionAnchor a) =>
        (a.point - startPoint).dx * unitVector.dx +
        (a.point - startPoint).dy * unitVector.dy;
    final faces = anchors.where((a) => a.feature == 'wallFace').toList()
      ..sort((a, b) => position(a).compareTo(position(b)));
    if (faces.map((a) => a.elementId).toSet().length < 2) return anchors;
    final firstId = faces.first.elementId;
    final lastId = faces.last.elementId;
    final lower = faces
        .where((a) => a.elementId == firstId)
        .map(position)
        .reduce((a, b) => a > b ? a : b);
    final upper = faces
        .where((a) => a.elementId == lastId)
        .map(position)
        .reduce((a, b) => a < b ? a : b);
    return anchors
        .where(
          (a) => position(a) >= lower - 1e-6 && position(a) <= upper + 1e-6,
        )
        .toList();
  }

  List<Offset> get witnessPoints => isChain
      ? measuredAnchors.map((a) => a.point).toList()
      : [startPoint, endPoint];
  List<Offset> get dimensionPoints {
    final u = unitVector;
    final values = witnessPoints.map((p) {
      final d = p - startPoint;
      return d.dx * u.dx + d.dy * u.dy;
    }).toList()..sort();
    final unique = <double>[];
    for (final value in values) {
      if (unique.isEmpty || (value - unique.last).abs() > 1e-6) {
        unique.add(value);
      }
    }
    return unique.map((t) => lineStart + u * t).toList();
  }

  double get length => arc?.length ?? chordLength;

  String get displayText {
    if (customText != null && customText!.trim().isNotEmpty) {
      return customText!;
    }
    return length.toStringAsFixed(2);
  }

  ArchitectDimension copyWith({
    String? id,
    Offset? startPoint,
    Offset? endPoint,
    double? offsetDistance,
    String? customText,
    List<ArchitectDimensionAnchor>? anchors,
    Offset? direction,
    bool? showOverall,
    ArchitectDimensionStyle? style,
    double? arcBulge,
    bool? exteriorOnPositiveSide,
  }) => ArchitectDimension(
    id: id ?? this.id,
    startPoint: startPoint ?? this.startPoint,
    endPoint: endPoint ?? this.endPoint,
    offsetDistance: offsetDistance ?? this.offsetDistance,
    customText: customText ?? this.customText,
    anchors: anchors ?? this.anchors,
    direction: direction ?? this.direction,
    showOverall: showOverall ?? this.showOverall,
    style: style ?? this.style,
    arcBulge: arcBulge ?? this.arcBulge,
    exteriorOnPositiveSide: exteriorOnPositiveSide ?? this.exteriorOnPositiveSide,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'startPoint': {'x': startPoint.dx, 'y': startPoint.dy},
    'endPoint': {'x': endPoint.dx, 'y': endPoint.dy},
    'offsetDistance': offsetDistance,
    'customText': customText,
    'style': style.name,
    if (anchors.isNotEmpty) 'anchors': anchors.map((a) => a.toJson()).toList(),
    if (direction != null)
      'direction': {'x': direction!.dx, 'y': direction!.dy},
    if (anchors.isNotEmpty) 'showOverall': showOverall,
    if (isCurved) 'arcBulge': arcBulge,
    if (exteriorOnPositiveSide != null)
      'exteriorOnPositiveSide': exteriorOnPositiveSide,
  };

  factory ArchitectDimension.fromJson(Map<String, dynamic> json) =>
      ArchitectDimension(
        id: json['id'] as String,
        startPoint: Offset(
          (json['startPoint']['x'] as num).toDouble(),
          (json['startPoint']['y'] as num).toDouble(),
        ),
        endPoint: Offset(
          (json['endPoint']['x'] as num).toDouble(),
          (json['endPoint']['y'] as num).toDouble(),
        ),
        offsetDistance: (json['offsetDistance'] as num?)?.toDouble() ?? 0.50,
        exteriorOnPositiveSide: json['exteriorOnPositiveSide'] as bool?,
        customText: json['customText'] as String?,
        showOverall: json['showOverall'] as bool? ?? true,
        style:
            ArchitectDimensionStyle.values
                .where((style) => style.name == json['style'])
                .firstOrNull ??
            ArchitectDimensionStyle.exterior,
        anchors: (json['anchors'] as List? ?? [])
            .map(
              (a) =>
                  ArchitectDimensionAnchor.fromJson(a as Map<String, dynamic>),
            )
            .toList(),
        direction: json['direction'] == null
            ? null
            : Offset(
                (json['direction']['x'] as num).toDouble(),
                (json['direction']['y'] as num).toDouble(),
              ),
        arcBulge: (json['arcBulge'] as num?)?.toDouble() ?? 0.0,
      );
}

// ===========================================================================
// 6. ARCHITECTURAL ELEVATION MARKER (НИВОВА КОТА ±0.00)
// ===========================================================================

// === SECTION: [SEC-03-MODELS] CLASSES & HELPERS (ArchitectElevationMarker) ===
// --- SUBSECTION: [TAG:ARCH_ELEMENT_ARCHITEC_3] Declarations: `ArchitectElevationMarker`, `ArchitectLineEndCap`, `RoofSlopeFormat`, `RoofSlopeDirection` (+3 more) ---
class ArchitectElevationMarker {
  final String id;
  final Offset _position;
  final Offset? leaderAnchor;
  final double elevation;
  final String? label;
  final ArchitectLevelSymbol symbol;
  final BimDistanceUnit? units;
  final int? decimals;

  /// Unset facade markers show the absolute level only at project zero.
  final bool? showAbsoluteElevation;

  const ArchitectElevationMarker({
    required this.id,
    required Offset position,
    this.leaderAnchor,
    required this.elevation,
    this.label,
    this.symbol = ArchitectLevelSymbol.automatic,
    this.units,
    this.decimals,
    this.showAbsoluteElevation,
  }) : _position = position;

  bool get showsAbsoluteOnFacade =>
      showAbsoluteElevation ?? (elevation.abs() < 1e-8);

  /// A projected label sits at the height of its witness point, including
  /// drawings saved when the label could be placed off-level.
  Offset get position {
    final anchor = leaderAnchor;
    return anchor == null || anchor.dy == _position.dy
        ? _position
        : Offset(_position.dx, anchor.dy);
  }

  String get formattedElevation => formatArchitectLevel(
    elevation,
    units: units ?? BimDistanceUnit.meters,
    decimals: decimals ?? 2,
  );

  ArchitectElevationMarker moveInProjection(double dy, {double dx = 0}) =>
      copyWith(
        position: position + Offset(dx, dy),
        elevation: elevation - dy,
        leaderAnchor: (leaderAnchor ?? (dx.abs() > 1e-7 ? position : null))
            ?.translate(0, dy),
      );

  ArchitectElevationMarker copyWith({
    String? id,
    Offset? position,
    Offset? leaderAnchor,
    double? elevation,
    String? label,
    ArchitectLevelSymbol? symbol,
    BimDistanceUnit? units,
    int? decimals,
    bool? showAbsoluteElevation,
    bool inheritUnits = false,
    bool inheritDecimals = false,
  }) => ArchitectElevationMarker(
    id: id ?? this.id,
    position: position ?? this.position,
    leaderAnchor: leaderAnchor ?? this.leaderAnchor,
    elevation: elevation ?? this.elevation,
    label: label ?? this.label,
    symbol: symbol ?? this.symbol,
    units: inheritUnits ? null : units ?? this.units,
    decimals: inheritDecimals ? null : decimals ?? this.decimals,
    showAbsoluteElevation: showAbsoluteElevation ?? this.showAbsoluteElevation,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'position': {'x': position.dx, 'y': position.dy},
    if (leaderAnchor case final anchor?)
      'leaderAnchor': {'x': anchor.dx, 'y': anchor.dy},
    'elevation': elevation,
    'label': label,
    'symbol': symbol.name,
    if (units != null) 'levelUnits': units!.name,
    if (decimals != null) 'levelDecimals': decimals,
    if (showAbsoluteElevation != null)
      'showAbsoluteElevation': showAbsoluteElevation,
  };

  factory ArchitectElevationMarker.fromJson(Map<String, dynamic> json) =>
      ArchitectElevationMarker(
        id: json['id'] as String,
        position: Offset(
          (json['position']['x'] as num).toDouble(),
          (json['position']['y'] as num).toDouble(),
        ),
        leaderAnchor: switch (json['leaderAnchor']) {
          {'x': final num x, 'y': final num y} =>
            Offset(x.toDouble(), y.toDouble()),
          _ => null,
        },
        elevation: (json['elevation'] as num?)?.toDouble() ?? 0,
        label: json['label'] as String?,
        symbol:
            ArchitectLevelSymbol.values
                .where((s) => s.name == json['symbol'])
                .firstOrNull ??
            ArchitectLevelSymbol.automatic,
        units: BimDistanceUnit.values
            .where((u) => u.name == json['levelUnits'])
            .firstOrNull,
        decimals: (json['levelDecimals'] as num?)?.toInt().clamp(0, 4),
        showAbsoluteElevation: json['showAbsoluteElevation'] as bool?,
      );
}

// ===========================================================================
// 7. ARCHITECTURAL TEXT ANNOTATION
// ===========================================================================

enum ArchitectLineEndCap {
  none,
  arrowFilled,
  arrowOpen,
  dotFilled,
  dotOpen,
  tick,
}

enum RoofSlopeFormat { percent, degree, both }
enum RoofSlopeDirection { downslope, upslope }

class ArchitectRoofSlopeArrow {
  final String id;
  final String roofPlaneId;
  final Offset position;
  final RoofSlopeFormat format;
  final RoofSlopeDirection direction;
  final double arrowLength;
  final double strokeWidth;
  final double fontSize;
  final int colorValue;

  const ArchitectRoofSlopeArrow({
    required this.id,
    required this.roofPlaneId,
    required this.position,
    this.format = RoofSlopeFormat.both,
    this.direction = RoofSlopeDirection.downslope,
    this.arrowLength = 1.2,
    this.strokeWidth = 1.6,
    this.fontSize = 0.22,
    this.colorValue = 0xFF212121,
  });

  ArchitectRoofSlopeArrow copyWith({
    String? id,
    String? roofPlaneId,
    Offset? position,
    RoofSlopeFormat? format,
    RoofSlopeDirection? direction,
    double? arrowLength,
    double? strokeWidth,
    double? fontSize,
    int? colorValue,
  }) => ArchitectRoofSlopeArrow(
    id: id ?? this.id,
    roofPlaneId: roofPlaneId ?? this.roofPlaneId,
    position: position ?? this.position,
    format: format ?? this.format,
    direction: direction ?? this.direction,
    arrowLength: arrowLength ?? this.arrowLength,
    strokeWidth: strokeWidth ?? this.strokeWidth,
    fontSize: fontSize ?? this.fontSize,
    colorValue: colorValue ?? this.colorValue,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'roofPlaneId': roofPlaneId,
    'position': {'x': position.dx, 'y': position.dy},
    'format': format.name,
    'direction': direction.name,
    'arrowLength': arrowLength,
    'strokeWidth': strokeWidth,
    'fontSize': fontSize,
    'colorValue': colorValue,
  };

  factory ArchitectRoofSlopeArrow.fromJson(Map<String, dynamic> json) =>
      ArchitectRoofSlopeArrow(
        id: json['id'] as String,
        roofPlaneId: json['roofPlaneId'] as String? ?? '',
        position: Offset(
          (json['position']['x'] as num).toDouble(),
          (json['position']['y'] as num).toDouble(),
        ),
        format: RoofSlopeFormat.values.where((f) => f.name == json['format']).firstOrNull ?? RoofSlopeFormat.both,
        direction: RoofSlopeDirection.values.where((d) => d.name == json['direction']).firstOrNull ?? RoofSlopeDirection.downslope,
        arrowLength: (json['arrowLength'] as num?)?.toDouble() ?? 1.2,
        strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 1.6,
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 0.22,
        colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF212121,
      );
}

class ArchitectAnnotation {
  final String id;
  final Offset position;
  final String text;

  /// Legacy model-space font height. Paper sizes live in ArchitectDocument.
  final double fontSize;
  final double rotationDeg;
  final TextAlign alignment;
  final int fontWeight;
  final bool italic, underline, bordered;
  final int colorValue;

  /// Multileader extensions
  final bool hasLeader;
  final Offset? leaderArrowPoint;
  final Offset? leaderLandingPoint;
  final ArchitectLineEndCap leaderArrowStyle;
  final double leaderArrowSize;
  final double leaderLandingLength;

  const ArchitectAnnotation({
    required this.id,
    required this.position,
    required this.text,
    this.fontSize = .30,
    this.rotationDeg = 0,
    this.alignment = TextAlign.left,
    this.fontWeight = 600,
    this.italic = false,
    this.underline = false,
    bool? bordered,
    this.colorValue = 0xFF212121,
    this.hasLeader = false,
    this.leaderArrowPoint,
    this.leaderLandingPoint,
    this.leaderArrowStyle = ArchitectLineEndCap.arrowFilled,
    this.leaderArrowSize = 2.5,
    this.leaderLandingLength = 0.8,
  }) : bordered = bordered ?? hasLeader;

  ArchitectAnnotation copyWith({
    String? id,
    Offset? position,
    String? text,
    double? fontSize,
    double? rotationDeg,
    TextAlign? alignment,
    int? fontWeight,
    bool? italic,
    bool? underline,
    bool? bordered,
    int? colorValue,
    bool? hasLeader,
    Offset? leaderArrowPoint,
    Offset? leaderLandingPoint,
    ArchitectLineEndCap? leaderArrowStyle,
    double? leaderArrowSize,
    double? leaderLandingLength,
  }) => ArchitectAnnotation(
    id: id ?? this.id,
    position: position ?? this.position,
    text: text ?? this.text,
    fontSize: fontSize ?? this.fontSize,
    rotationDeg: rotationDeg ?? this.rotationDeg,
    alignment: alignment ?? this.alignment,
    fontWeight: fontWeight ?? this.fontWeight,
    italic: italic ?? this.italic,
    underline: underline ?? this.underline,
    bordered: bordered ?? this.bordered,
    colorValue: colorValue ?? this.colorValue,
    hasLeader: hasLeader ?? this.hasLeader,
    leaderArrowPoint: leaderArrowPoint ?? this.leaderArrowPoint,
    leaderLandingPoint: leaderLandingPoint ?? this.leaderLandingPoint,
    leaderArrowStyle: leaderArrowStyle ?? this.leaderArrowStyle,
    leaderArrowSize: leaderArrowSize ?? this.leaderArrowSize,
    leaderLandingLength: leaderLandingLength ?? this.leaderLandingLength,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'position': {'x': position.dx, 'y': position.dy},
    'text': text,
    'fontSize': fontSize,
    'rotationDeg': rotationDeg,
    'alignment': alignment.name,
    'fontWeight': fontWeight,
    'italic': italic,
    'underline': underline,
    if (bordered || hasLeader) 'bordered': bordered,
    'colorValue': colorValue,
    if (hasLeader) ...{
      'hasLeader': true,
      if (leaderArrowPoint != null)
        'leaderArrowPoint': {'x': leaderArrowPoint!.dx, 'y': leaderArrowPoint!.dy},
      if (leaderLandingPoint != null)
        'leaderLandingPoint': {'x': leaderLandingPoint!.dx, 'y': leaderLandingPoint!.dy},
      'leaderArrowStyle': leaderArrowStyle.name,
      'leaderArrowSize': leaderArrowSize,
      'leaderLandingLength': leaderLandingLength,
    },
  };

  factory ArchitectAnnotation.fromJson(Map<String, dynamic> json) =>
      ArchitectAnnotation(
        id: json['id'] as String,
        position: Offset(
          (json['position']['x'] as num).toDouble(),
          (json['position']['y'] as num).toDouble(),
        ),
        text: json['text'] as String? ?? '',
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? .30,
        rotationDeg: (json['rotationDeg'] as num?)?.toDouble() ?? 0,
        alignment:
            TextAlign.values
                .where((a) => a.name == json['alignment'])
                .firstOrNull ??
            TextAlign.left,
        fontWeight: ((json['fontWeight'] as num?)?.toInt() ?? 600).clamp(
          100,
          900,
        ),
        italic: json['italic'] == true,
        underline: json['underline'] == true,
        bordered: json.containsKey('bordered')
            ? json['bordered'] == true
            : json['hasLeader'] == true,
        colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF212121,
        hasLeader: json['hasLeader'] == true,
        leaderArrowPoint: json['leaderArrowPoint'] is Map
            ? Offset(
                (json['leaderArrowPoint']['x'] as num).toDouble(),
                (json['leaderArrowPoint']['y'] as num).toDouble(),
              )
            : null,
        leaderLandingPoint: json['leaderLandingPoint'] is Map
            ? Offset(
                (json['leaderLandingPoint']['x'] as num).toDouble(),
                (json['leaderLandingPoint']['y'] as num).toDouble(),
              )
            : null,
        leaderArrowStyle: ArchitectLineEndCap.values
                .where((c) => c.name == json['leaderArrowStyle'])
                .firstOrNull ??
            ArchitectLineEndCap.arrowFilled,
        leaderArrowSize: (json['leaderArrowSize'] as num?)?.toDouble() ?? 2.5,
        leaderLandingLength: (json['leaderLandingLength'] as num?)?.toDouble() ?? 0.8,
      );
}

// ===========================================================================
// 8. 2D CAD PRIMITIVES (LINE, RECT, CIRCLE, ARC, MASK, SPLINE, ELLIPSE)
// ===========================================================================

enum CadPrimitiveType {
  line,
  rect,
  circle,
  hatch,
  polyline,
  arc,
  mask,
  spline,
  ellipse,
}

// === SECTION: [SEC-04-ARCHITEC] CLASS ArchitectCadPrimitive ===
// --- SUBSECTION: [TAG:ARCH_ELEMENT_ARCHITEC_4] Declarations: `ArchitectCadPrimitive` ---
class ArchitectCadPrimitive {
  // Publication renders eight legacy stroke units per paper millimetre.
  static const strokeUnitsPerPaperMm = 8.0;
  final List<List<Offset>> holes;
  final String id;
  final CadPrimitiveType type;
  final Offset startPoint;
  final Offset endPoint;
  final int colorValue; // ARGB
  final String? colorPresetId;
  ArchitectDrawingColor get drawingColor =>
      ArchitectDrawingColor(colorValue, presetId: colorPresetId);
  final List<Offset>? polygon;
  final bool? closed;
  final double strokeWidth;
  final ArchitectLineStyle lineStyle;
  final ArchitectHatchPattern hatchPattern;
  final double hatchScale, hatchAngle;
  final bool hatchBorder;

  /// Curvature, polyline segment bulges, and width
  final double? arcBulge;
  final List<double>? bulges;
  final double? customWidth;

  /// Mask frame border
  final bool? maskBorder;

  /// Ellipse parameters
  final double? radiusX;
  final double? radiusY;
  final double? rotationDeg;
  final bool? isArc;
  final double? startAngleDeg;
  final double? endAngleDeg;

  /// Line end caps
  final ArchitectLineEndCap startCap;
  final ArchitectLineEndCap endCap;
  final double capSize;

  const ArchitectCadPrimitive({
    required this.id,
    this.holes = const [],
    required this.type,
    required this.startPoint,
    required this.endPoint,
    this.colorValue = 0xFF424242,
    this.colorPresetId,
    this.strokeWidth = 1.0,
    this.lineStyle = ArchitectLineStyle.solid,
    this.hatchPattern = ArchitectHatchPattern.diagonal,
    this.hatchScale = 1,
    this.hatchAngle = 0,
    this.hatchBorder = true,
    this.polygon,
    this.closed,
    this.arcBulge,
    this.bulges,
    this.customWidth,
    this.maskBorder,
    this.radiusX,
    this.radiusY,
    this.rotationDeg,
    this.isArc,
    this.startAngleDeg,
    this.endAngleDeg,
    this.startCap = ArchitectLineEndCap.none,
    this.endCap = ArchitectLineEndCap.none,
    this.capSize = 2.5,
  });

  bool get isCurved => arcBulge != null && arcBulge!.abs() > 1e-6;

  ArchitectWallArc? get arc =>
      (type == CadPrimitiveType.arc || (type == CadPrimitiveType.line && isCurved))
          ? ArchitectWallArc(startPoint, endPoint, arcBulge ?? 0.0)
          : null;

  List<Offset> get polygonCorners {
    if (isClosedPolyline || type == CadPrimitiveType.mask || (type == CadPrimitiveType.spline && closed == true)) {
      return contourPoints;
    }
    if (polygon != null) return polygon!;
    if (type == CadPrimitiveType.arc && arc != null) {
      return arc!.face(0, 0);
    }
    final rect = Rect.fromPoints(startPoint, endPoint);
    return [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  }

  bool get isClosedPolyline =>
      (type == CadPrimitiveType.polyline || type == CadPrimitiveType.mask || type == CadPrimitiveType.spline) &&
      (closed ??
          (linePoints.length > 2 && linePoints.first == linePoints.last));

  List<Offset> get contourPoints =>
      isClosedPolyline && linePoints.first == linePoints.last
      ? linePoints.sublist(0, linePoints.length - 1)
      : linePoints;

  bool get isPolygon =>
      type == CadPrimitiveType.rect ||
      type == CadPrimitiveType.hatch ||
      type == CadPrimitiveType.mask ||
      isClosedPolyline;

  /// Connected vertices; an explicit closed path exposes its closing segment.
  List<Offset> get linePoints {
    final points = (type == CadPrimitiveType.polyline || type == CadPrimitiveType.mask || type == CadPrimitiveType.spline)
        ? polygon ?? [startPoint, endPoint]
        : [startPoint, endPoint];
    return closed == true && points.length > 2 && points.first != points.last
        ? [...points, points.first]
        : points;
  }

  static void validatePolyline(List<Offset> points) {
    if (points.length < 2 ||
        points.any((p) => !p.dx.isFinite || !p.dy.isFinite)) {
      throw ArgumentError('Invalid polyline vertices');
    }
    for (var i = 1; i < points.length; i++) {
      if ((points[i] - points[i - 1]).distance < .001) {
        throw ArgumentError('Polyline segment is too short');
      }
    }
  }

  ArchitectCadPrimitive copyWith({
    String? id,
    List<List<Offset>>? holes,
    CadPrimitiveType? type,
    Offset? startPoint,
    Offset? endPoint,
    int? colorValue,
    String? colorPresetId,
    bool clearColorPreset = false,
    double? strokeWidth,
    ArchitectLineStyle? lineStyle,
    ArchitectHatchPattern? hatchPattern,
    double? hatchScale,
    double? hatchAngle,
    bool? hatchBorder,
    List<Offset>? polygon,
    bool? closed,
    double? arcBulge,
    List<double>? bulges,
    double? customWidth,
    bool? maskBorder,
    double? radiusX,
    double? radiusY,
    double? rotationDeg,
    bool? isArc,
    double? startAngleDeg,
    double? endAngleDeg,
    ArchitectLineEndCap? startCap,
    ArchitectLineEndCap? endCap,
    double? capSize,
  }) => ArchitectCadPrimitive(
    id: id ?? this.id,
    holes: holes ?? this.holes,
    type: type ?? this.type,
    startPoint: startPoint ?? this.startPoint,
    endPoint: endPoint ?? this.endPoint,
    colorValue: colorValue ?? this.colorValue,
    colorPresetId:
        clearColorPreset ||
            (colorValue != null &&
                colorPresetId == null &&
                (colorValue & 0xFFFFFF) != (this.colorValue & 0xFFFFFF))
        ? null
        : colorPresetId ?? this.colorPresetId,
    strokeWidth: strokeWidth ?? this.strokeWidth,
    lineStyle: lineStyle ?? this.lineStyle,
    hatchPattern: hatchPattern ?? this.hatchPattern,
    hatchScale: hatchScale ?? this.hatchScale,
    hatchAngle: hatchAngle ?? this.hatchAngle,
    hatchBorder: hatchBorder ?? this.hatchBorder,
    polygon: polygon ?? this.polygon,
    closed: closed ?? this.closed ?? (isClosedPolyline ? true : null),
    arcBulge: arcBulge ?? this.arcBulge,
    bulges: bulges ?? this.bulges,
    customWidth: customWidth ?? this.customWidth,
    maskBorder: maskBorder ?? this.maskBorder,
    radiusX: radiusX ?? this.radiusX,
    radiusY: radiusY ?? this.radiusY,
    rotationDeg: rotationDeg ?? this.rotationDeg,
    isArc: isArc ?? this.isArc,
    startAngleDeg: startAngleDeg ?? this.startAngleDeg,
    endAngleDeg: endAngleDeg ?? this.endAngleDeg,
    startCap: startCap ?? this.startCap,
    endCap: endCap ?? this.endCap,
    capSize: capSize ?? this.capSize,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    if (holes.isNotEmpty) 'holes': ArchitectContour.write(holes),
    'type': type.name,
    if (type == CadPrimitiveType.polyline || type == CadPrimitiveType.mask || type == CadPrimitiveType.spline)
      'closed': isClosedPolyline,
    'startPoint': {'x': startPoint.dx, 'y': startPoint.dy},
    'endPoint': {'x': endPoint.dx, 'y': endPoint.dy},
    'colorValue': colorValue,
    if (colorPresetId != null) 'colorPresetId': colorPresetId,
    'strokeWidth': strokeWidth,
    if (type != CadPrimitiveType.circle) 'lineStyle': lineStyle.toJson(),
    if (type == CadPrimitiveType.hatch) ...{
      'hatchPattern': hatchPattern.toJson(),
      'hatchScale': hatchScale,
      'hatchAngle': hatchAngle,
      'hatchBorder': hatchBorder,
    },
    if (polygon != null)
      'polygon': [
        for (final p in polygon!) {'x': p.dx, 'y': p.dy},
      ],
    if (arcBulge != null) 'arcBulge': arcBulge,
    if (bulges != null) 'bulges': bulges,
    if (customWidth != null) 'customWidth': customWidth,
    if (maskBorder != null) 'maskBorder': maskBorder,
    if (radiusX != null) 'radiusX': radiusX,
    if (radiusY != null) 'radiusY': radiusY,
    if (rotationDeg != null) 'rotationDeg': rotationDeg,
    if (isArc != null) 'isArc': isArc,
    if (startAngleDeg != null) 'startAngleDeg': startAngleDeg,
    if (endAngleDeg != null) 'endAngleDeg': endAngleDeg,
    if (startCap != ArchitectLineEndCap.none) 'startCap': startCap.name,
    if (endCap != ArchitectLineEndCap.none) 'endCap': endCap.name,
    if (capSize != 2.5) 'capSize': capSize,
  };

  factory ArchitectCadPrimitive.fromJson(Map<String, dynamic> json) =>
      ArchitectCadPrimitive(
        id: json['id'] as String,
        holes: ArchitectContour.read(json['holes']),
        closed: json['closed'] as bool?,
        type: CadPrimitiveType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => CadPrimitiveType.line,
        ),
        startPoint: Offset(
          (json['startPoint']['x'] as num).toDouble(),
          (json['startPoint']['y'] as num).toDouble(),
        ),
        endPoint: Offset(
          (json['endPoint']['x'] as num).toDouble(),
          (json['endPoint']['y'] as num).toDouble(),
        ),
        colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF424242,
        colorPresetId: json['colorPresetId'] as String?,
        strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 1.0,
        hatchPattern: json['hatchPattern'] is Map
            ? ArchitectHatchPattern.fromJson(
                Map<String, dynamic>.from(json['hatchPattern'] as Map),
              )
            : ArchitectHatchPattern.diagonal,
        hatchScale: (json['hatchScale'] as num?)?.toDouble() ?? 1,
        hatchAngle: (json['hatchAngle'] as num?)?.toDouble() ?? 0,
        hatchBorder: json['hatchBorder'] as bool? ?? true,
        lineStyle: json['lineStyle'] is Map
            ? ArchitectLineStyle.fromJson(
                Map<String, dynamic>.from(json['lineStyle'] as Map),
              )
            : ArchitectLineStyle.solid,
        polygon: (json['polygon'] as List?)
            ?.map(
              (p) => Offset(
                (p['x'] as num).toDouble(),
                (p['y'] as num).toDouble(),
              ),
            )
            .toList(),
        arcBulge: (json['arcBulge'] as num?)?.toDouble(),
        bulges: (json['bulges'] as List?)
            ?.map((b) => (b as num).toDouble())
            .toList(),
        customWidth: (json['customWidth'] as num?)?.toDouble(),
        maskBorder: json['maskBorder'] as bool?,
        radiusX: (json['radiusX'] as num?)?.toDouble(),
        radiusY: (json['radiusY'] as num?)?.toDouble(),
        rotationDeg: (json['rotationDeg'] as num?)?.toDouble(),
        isArc: json['isArc'] as bool?,
        startAngleDeg: (json['startAngleDeg'] as num?)?.toDouble(),
        endAngleDeg: (json['endAngleDeg'] as num?)?.toDouble(),
        startCap: ArchitectLineEndCap.values
                .where((c) => c.name == json['startCap'])
                .firstOrNull ??
            ArchitectLineEndCap.none,
        endCap: ArchitectLineEndCap.values
                .where((c) => c.name == json['endCap'])
                .firstOrNull ??
            ArchitectLineEndCap.none,
        capSize: (json['capSize'] as num?)?.toDouble() ?? 2.5,
      );
}
