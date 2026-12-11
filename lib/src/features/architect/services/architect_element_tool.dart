import 'architect_ellipse_geometry.dart';
import '../rendering/architect_annotation_layout.dart';
import '../rendering/architect_elements_painter_helper.dart';
import '../rendering/architect_roof_painter_helper.dart';
import '../models/architect_contour.dart';
import '../rendering/architect_special_wall_geometry.dart';
import 'architect_roof_drainage_geometry.dart';
import 'architect_roof_junctions.dart';
import '../models/architect_line_style.dart';
import 'architect_spline_geometry.dart';
// === SECTION: ARCHITECTURAL ELEMENT TOOL ===
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'architect_element_id.dart';
import 'architect_fenestration_marks.dart';
import '../adapters/architect_element_adapters.dart';
import '../models/architect_column.dart';
import '../models/architect_elements.dart';
import 'architect_decorative_geometry.dart';
import '../rendering/architect_dimension_layout.dart';
import '../models/architect_project.dart';
import '../models/architect_grid_axis.dart';
import '../models/architect_door.dart';
import '../models/architect_wall.dart';
import '../models/architect_window.dart';
import '../models/architect_fenestration_style.dart';
import '../models/architect_zone.dart';
import '../../bim_editing/geometry/bim_transform_2d.dart';
import '../rendering/architect_2d_painter.dart' show ArchitectTool;
import 'architect_wall_relations.dart';
import 'architect_floor_drain_geometry.dart';
import 'architect_mirror_geometry.dart';
import 'architect_polygon_geometry.dart';

// ============================================================================
// MASTER ARCHITECT ELEMENT TOOL LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_element_tool.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-ELEMENTS]  [Tag:Element_Tool] Drafting, Picking And Element Operations
// [SEC-02-TRANSFORMS]  [Tag:Element_Transforms] Duplicate, Rotate, Flip And Mirror
//   ↳ [SUB]        [TAG:ELEMENT_MIRROR] Model-space reflection and local handedness
//   ↳ [SUB]        [TAG:ELEMENT_MIRROR_BATCH] Reflection with group and dimension associations
// [SEC-03-HELPERS]  [Tag:Element_Helpers] Deletion, Connected Chains And Distance
// ============================================================================

// === SECTION: [SEC-01-ELEMENTS] [TAG:ELEMENT_TOOL] Drafting, picking and element operations ===
/// Unified controller and interaction manager for specialized architectural drafting elements
/// (windows, columns, beams, slabs, openings, stairs, dimensions, elevation markers, annotations, and CAD primitives).
class ArchitectElementTool extends ChangeNotifier {
  // Window options
  double windowWidth = 1.20;
  double windowHeight = 1.40;
  double windowSill = 0.90;
  bool windowHasCasing = false;
  ArchitectFenestrationStyle? activeWindowStyle;
  ArchitectFenestrationStyle? activeDoorStyle;

  // Column options
  ColumnShape columnShape = ColumnShape.rectangular;
  double columnWidth = 0.25;
  double columnDepth = 0.40;
  double? columnHeight;
  double columnBaseOffset = 0.0;

  static ({ColumnShape shape, double width, double depth})
  columnDefaultsForScheme(ArchitectStructuralScheme scheme) => switch (scheme) {
    ArchitectStructuralScheme.flatSlab => (
      shape: ColumnShape.rectangular,
      width: 0.25,
      depth: 0.40,
    ),
    ArchitectStructuralScheme.beamAndSlab => (
      shape: ColumnShape.rectangular,
      width: 0.25,
      depth: 0.25,
    ),
    ArchitectStructuralScheme.sandwichPanels => (
      shape: ColumnShape.rectangular,
      width: 0.20,
      depth: 0.20,
    ),
    ArchitectStructuralScheme.roundLogs => (
      shape: ColumnShape.circular,
      width: 0.24,
      depth: 0.24,
    ),
    ArchitectStructuralScheme.studFrame => (
      shape: ColumnShape.rectangular,
      width: 0.15,
      depth: 0.15,
    ),
  };

  // Beam options
  double beamWidth = 0.25;
  double beamDepth = 0.40;
  double beamBaseOffset = 2.20;
  double beamSlopeDegrees = 0.0;

  static ({double width, double depth}) beamDefaultsForScheme(
    ArchitectStructuralScheme scheme,
  ) => switch (scheme) {
    ArchitectStructuralScheme.flatSlab => (width: 0.25, depth: 0.40),
    ArchitectStructuralScheme.beamAndSlab => (width: 0.25, depth: 0.50),
    ArchitectStructuralScheme.sandwichPanels => (width: 0.20, depth: 0.40),
    ArchitectStructuralScheme.roundLogs => (width: 0.18, depth: 0.24),
    ArchitectStructuralScheme.studFrame => (width: 0.14, depth: 0.24),
  };

  static String defaultBeamLabel(double width, double depth) =>
      'B ${(width * 100).round()}/${(depth * 100).round()}';

  // Stair options
  double stairWidth = 1.00;
  int stairSteps = 16;
  ArchitectStairDesign stairDesign = const ArchitectStairDesign(
    totalWidth: 2.40,
  );

  // Opening options
  OpeningType openingType = OpeningType.shaft;

  // Decorative 3D element options
  double decorativeDepth = 0.05;
  double decorativeSpanLength = 2.00;
  double decorativeFrameWidth = 0.12;
  double decorativeNormalOffset = 0.0;
  ArchitectDecorativeMaterial decorativeMaterial =
      ArchitectDecorativeMaterial.eps;
  ArchitectDecorativeElement? activeDecorativePreset;

  // Slab drafting state
  final List<Offset> slabDraftPoints = [];
  Offset? slabCandidatePoint;

  // Measurement tool state
  Offset? measureStart;
  Offset? measureEnd;

  // ===========================================================================
  // 1. CONFIGURATION SETTERS
  // ===========================================================================

  void setWindowParams({
    double? width,
    double? height,
    double? sill,
    bool? hasCasing,
  }) {
    if (width != null) windowWidth = width;
    if (height != null) windowHeight = height;
    if (sill != null) windowSill = sill;
    if (hasCasing != null) windowHasCasing = hasCasing;
    notifyListeners();
  }

  void setWindowStyle(ArchitectFenestrationStyle style) {
    activeWindowStyle = style;
    windowWidth = style.defaultWidth;
    windowHeight = style.defaultHeight;
    windowSill = style.defaultSillHeight;
    notifyListeners();
  }

  void setDoorStyle(ArchitectFenestrationStyle style) {
    activeDoorStyle = style;
    notifyListeners();
  }

  void setColumnParams({
    ColumnShape? shape,
    double? width,
    double? depth,
    double? height,
    bool clearHeight = false,
    double? baseOffset,
  }) {
    if (shape != null) columnShape = shape;
    if (width != null) columnWidth = width;
    if (depth != null) columnDepth = depth;
    if (clearHeight) {
      columnHeight = null;
    } else if (height != null) {
      columnHeight = height;
    }
    if (baseOffset != null) columnBaseOffset = baseOffset;
    notifyListeners();
  }

  void applyColumnSchemeDefaults(
    ArchitectStructuralScheme scheme, {
    bool resetVertical = false,
    bool notify = true,
  }) {
    final defaults = columnDefaultsForScheme(scheme);
    columnShape = defaults.shape;
    columnWidth = defaults.width;
    columnDepth = defaults.depth;
    if (resetVertical) {
      columnHeight = null;
      columnBaseOffset = 0.0;
    }
    if (notify) {
      notifyListeners();
    }
  }

  void applyBeamSchemeDefaults(
    ArchitectStructuralScheme scheme, {
    bool resetVertical = false,
    bool notify = true,
  }) {
    final defaults = beamDefaultsForScheme(scheme);
    beamWidth = defaults.width;
    beamDepth = defaults.depth;
    if (resetVertical) {
      beamBaseOffset = 2.20;
      beamSlopeDegrees = 0.0;
    }
    if (notify) {
      notifyListeners();
    }
  }

  void setBeamParams({
    double? width,
    double? depth,
    double? baseOffset,
    double? slopeDegrees,
  }) {
    if (width != null) beamWidth = width;
    if (depth != null) beamDepth = depth;
    if (baseOffset != null) beamBaseOffset = baseOffset;
    if (slopeDegrees != null) {
      beamSlopeDegrees = slopeDegrees.clamp(-75.0, 75.0);
    }
    notifyListeners();
  }

  void setStairParams({
    double? width,
    int? steps,
    ArchitectStairDesign? design,
  }) {
    if (width != null) stairWidth = width;
    if (steps != null) stairSteps = steps;
    if (design != null) stairDesign = design;
    if (stairDesign.totalWidth != null &&
        stairDesign.totalWidth! < 2 * stairWidth) {
      stairDesign = stairDesign.copyWith(totalWidth: 2 * stairWidth + 0.1);
    }
    notifyListeners();
  }

  void setOpeningType(OpeningType type) {
    openingType = type;
    notifyListeners();
  }

  void setDecorativeParams({
    double? depth,
    double? spanLength,
    double? frameWidth,
    double? normalOffset,
    ArchitectDecorativeMaterial? material,
    ArchitectDecorativeElement? preset,
    bool clearPreset = false,
  }) {
    if (depth != null) decorativeDepth = depth;
    if (spanLength != null) decorativeSpanLength = spanLength;
    if (frameWidth != null) decorativeFrameWidth = frameWidth;
    if (normalOffset != null) decorativeNormalOffset = normalOffset;
    if (material != null) decorativeMaterial = material;
    if (clearPreset) {
      activeDecorativePreset = null;
    } else if (preset != null) {
      activeDecorativePreset = preset;
      decorativeDepth = preset.depth;
      decorativeSpanLength = preset.spanLength;
      decorativeFrameWidth = preset.frameWidth ?? 0.0;
      decorativeMaterial = preset.material;
    }
    notifyListeners();
  }

  // ===========================================================================
  // 2. WINDOW PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectWindow)? placeWindow({
    required ArchitectStorey storey,
    required Offset point,
    bool magnetic = true,
    Iterable<ArchitectWall>? existingWalls,
  }) {
    final placement = ArchitectOpeningPlacement.resolve(
      rawPoint: point,
      walls: storey.walls,
      openingWidth: windowWidth,
      magnetic: magnetic,
    );
    if (placement == null) return null;

    final targetWall = placement.wall;
    final now = ArchitectElementId.next('element');

    final newWindow = ArchitectWindow(
      id: 'win_$now',
      wallId: targetWall.id,
      offsetRatio: placement.offsetRatio,
      width: windowWidth,
      height: windowHeight,
      sillHeight: windowSill,
      specId: ArchitectFenestrationMarks.windowPlacement(
        walls: existingWalls ?? storey.walls,
        host: targetWall,
        width: windowWidth,
        height: windowHeight,
        sillHeight: windowSill,
      ),
      uuid: 'UUID_$now',
      styleId: activeWindowStyle?.id,
      style: activeWindowStyle,
      hasCasing: windowHasCasing,
    );

    final updatedWall = targetWall.addWindow(newWindow);
    final updatedWalls = storey.walls
        .map((w) => w.id == updatedWall.id ? updatedWall : w)
        .toList();

    return (storey.copyWith(walls: updatedWalls), newWindow);
  }

  // ===========================================================================
  // 3. COLUMN PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectColumn) placeColumn({
    required ArchitectStorey storey,
    required Offset point,
    double rotationDeg = 0.0,
    String? label,
    Iterable<ArchitectColumn>? existingColumns,
  }) {
    final now = ArchitectElementId.next('element');
    final effectiveExisting = existingColumns ?? storey.columns;
    final colLabel = label ?? nextColumnLabel(effectiveExisting);
    final newColumn = ArchitectColumn(
      id: 'col_$now',
      position: point,
      shape: columnShape,
      width: columnWidth,
      depth: columnDepth,
      height: columnHeight,
      baseOffset: columnBaseOffset,
      rotationDeg: rotationDeg,
      label: colLabel,
    );

    return (
      storey.copyWith(columns: [...storey.columns, newColumn]),
      newColumn,
    );
  }

  /// Calculates the next sequential column label (e.g. C1, C2, C3 or K1, K2...).
  static String nextColumnLabel(Iterable<ArchitectColumn> existing) {
    var maxNum = 0;
    String prefix = 'C';
    final regex = RegExp(r'^([A-Za-zА-Яа-я]+)?(\d+)$');
    for (final col in existing) {
      final m = regex.firstMatch(col.label.trim());
      if (m != null) {
        if (m.group(1) != null && m.group(1)!.isNotEmpty) {
          prefix = m.group(1)!;
        }
        final val = int.tryParse(m.group(2)!);
        if (val != null && val > maxNum) {
          maxNum = val;
        }
      }
    }
    return '$prefix${maxNum + 1}';
  }

  // ===========================================================================
  // 4. BEAM PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectBeam)? placeBeam({
    required ArchitectStorey storey,
    required Offset start,
    required Offset end,
  }) {
    if ((end - start).distance < 0.20) return null;
    final now = ArchitectElementId.next('element');
    final newBeam = ArchitectBeam(
      id: 'beam_$now',
      startPoint: start,
      endPoint: end,
      width: beamWidth,
      depth: beamDepth,
      baseOffset: beamBaseOffset,
      slopeDegrees: beamSlopeDegrees,
      label: defaultBeamLabel(beamWidth, beamDepth),
    );

    return (storey.copyWith(beams: [...storey.beams, newBeam]), newBeam);
  }

  // ===========================================================================
  // 5. SLAB DRAFTING
  // ===========================================================================

  bool addSlabPoint(Offset point) {
    if (slabDraftPoints.isNotEmpty &&
        (point - slabDraftPoints.last).distance < 0.10) {
      return false;
    }
    slabDraftPoints.add(point);
    notifyListeners();
    return true;
  }

  void updateSlabCandidate(Offset? candidate) {
    slabCandidatePoint = candidate;
    notifyListeners();
  }

  (ArchitectStorey, ArchitectSlab)? commitSlab({
    required ArchitectStorey storey,
    double thickness = 0.16,
    ArchitectSlab? template,
    String? label,
  }) {
    if (!ArchitectPolygonGeometry.valid(slabDraftPoints)) return null;
    final now = ArchitectElementId.next('element');
    final newSlab = (template ?? ArchitectSlab(
      id: '', polygon: const [], thickness: thickness,
    )).copyWith(
      id: 'slab_$now',
      polygon: List<Offset>.from(slabDraftPoints),
      holes: const [],
      clearBulges: true,
      label: label ?? '',
    );

    slabDraftPoints.clear();
    slabCandidatePoint = null;
    notifyListeners();

    return (storey.copyWith(slabs: [...storey.slabs, newSlab]), newSlab);
  }

  void cancelSlabDrafting() {
    slabDraftPoints.clear();
    slabCandidatePoint = null;
    notifyListeners();
  }

  // ===========================================================================
  // 6. OPENING PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectOpening)? placeOpening({
    required ArchitectStorey storey,
    bool inCeiling = false,
    required Offset p1,
    required Offset p2,
  }) {
    final rect = Rect.fromPoints(p1, p2);
    final circular = openingType == OpeningType.circular;
    final minimum = circular ? .02 : .15;
    if (rect.width + 1e-9 < minimum || rect.height + 1e-9 < minimum) {
      return null;
    }
    final now = ArchitectElementId.next('element');
    final diameter = math.min(rect.width, rect.height);
    final boundary = circular
        ? [for (var i = 0; i < 48; i++)
            rect.center + Offset(math.cos(i * math.pi / 24),
                math.sin(i * math.pi / 24)) * (diameter / 2)]
        : [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
    final newOpening = ArchitectOpening(
      id: 'op_$now',
      boundary: boundary,
      type: openingType,
      inCeiling: inCeiling,
    );

    return (
      storey.copyWith(openings: [...storey.openings, newOpening]),
      newOpening,
    );
  }

  // ===========================================================================
  // 7. STAIR PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectStair)? placeStair({
    required ArchitectStorey storey,
    required Offset start,
    required Offset end,
  }) {
    if ((end - start).distance < 0.40) return null;
    final now = ArchitectElementId.next('element');
    final newStair = ArchitectStair.fromCorner(
      id: 'stair_$now',
      corner: start,
      directionPoint: end,
      width: stairWidth,
      stepCount: stairSteps,
    );

    return (storey.copyWith(stairs: [...storey.stairs, newStair]), newStair);
  }

  // ===========================================================================
  // 8. DIMENSION PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectDimension)? placeDimension({
    required ArchitectStorey storey,
    required Offset start,
    required Offset end,
  }) {
    if ((end - start).distance < 0.10) return null;
    final now = ArchitectElementId.next('element');
    final newDim = ArchitectDimension(
      id: 'dim_$now',
      startPoint: start,
      endPoint: end,
    );

    return (
      storey.copyWith(dimensions: [...storey.dimensions, newDim]),
      newDim,
    );
  }

  // ===========================================================================
  // 9. ELEVATION MARKER PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectElevationMarker) placeElevationMarker({
    required ArchitectStorey storey,
    required Offset point,
    required double elevation,
    Offset? leaderAnchor,
    ArchitectLevelSymbol symbol = ArchitectLevelSymbol.automatic,
  }) {
    final now = ArchitectElementId.next('element');
    final newMarker = ArchitectElevationMarker(
      id: 'elev_$now',
      position: point,
      leaderAnchor: leaderAnchor,
      elevation: elevation,
      symbol: symbol,
    );

    return (
      storey.copyWith(
        elevationMarkers: [...storey.elevationMarkers, newMarker],
      ),
      newMarker,
    );
  }

  // ===========================================================================
  // 10. ANNOTATION PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectAnnotation) placeAnnotation({
    required ArchitectStorey storey,
    required Offset point,
    required String text,
    double fontSize = 0.25,
    bool bordered = false,
  }) {
    final now = ArchitectElementId.next('element');
    final newAnnotation = ArchitectAnnotation(
      id: 'ann_$now',
      position: point,
      text: text,
      fontSize: fontSize,
      bordered: bordered,
    );

    return (
      storey.copyWith(annotations: [...storey.annotations, newAnnotation]),
      newAnnotation,
    );
  }

  // ===========================================================================
  // 11. CAD PRIMITIVE PLACEMENT
  // ===========================================================================

  (ArchitectStorey, ArchitectCadPrimitive)? placeCadPrimitive({
    required ArchitectStorey storey,
    required CadPrimitiveType type,
    required Offset start,
    required Offset end,
    int colorValue = 0xFF9E9E9E,
    double strokeWidth = 1.0,
    ArchitectLineStyle lineStyle = ArchitectLineStyle.solid,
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
    ArchitectLineEndCap startCap = ArchitectLineEndCap.none,
    ArchitectLineEndCap endCap = ArchitectLineEndCap.none,
    double capSize = 2.5,
  }) {
    if (type != CadPrimitiveType.spline &&
        type != CadPrimitiveType.mask &&
        type != CadPrimitiveType.polyline &&
        (end - start).distance < .001) {
      return null;
    }
    final now = ArchitectElementId.next('element');
    final newPrim = ArchitectCadPrimitive(
      id: 'cad_$now',
      type: type,
      startPoint: start,
      endPoint: end,
      colorValue: colorValue,
      strokeWidth: strokeWidth,
      lineStyle: lineStyle,
      polygon: polygon,
      closed: closed,
      arcBulge: arcBulge,
      bulges: bulges,
      customWidth: customWidth,
      maskBorder: maskBorder,
      radiusX: radiusX,
      radiusY: radiusY,
      rotationDeg: rotationDeg,
      isArc: isArc,
      startAngleDeg: startAngleDeg,
      endAngleDeg: endAngleDeg,
      startCap: startCap,
      endCap: endCap,
      capSize: capSize,
    );

    return (
      storey.copyWith(cadPrimitives: [...storey.cadPrimitives, newPrim]),
      newPrim,
    );
  }

  // ===========================================================================
  // 12. ELEMENT HIT TESTING (SELECT TOOL)
  // ===========================================================================

  /// Filter before hit testing so overlapping objects of other tools cannot
  /// capture a selection (including a door's host wall).
  Iterable<String> hitTestElementsForTool(
    ArchitectStorey storey,
    Offset point,
    double scale,
    ArchitectTool tool, {
    List<StructuralGridAxis> gridAxes = const [],
    ArchitectProject? annotationProject,
    String? drawingViewKey,
  }) {
    if (tool == ArchitectTool.select) {
      return hitTestElements(
        storey,
        point,
        scale,
        gridAxes: gridAxes,
        annotationProject: annotationProject,
        drawingViewKey: drawingViewKey,
      );
    }
    final scoped = storey.copyWith(
      walls: [
        if ([
          ArchitectTool.wall,
          ArchitectTool.door,
          ArchitectTool.window,
        ].contains(tool))
          for (final wall in storey.walls)
            wall.copyWith(
              doors: tool == ArchitectTool.door ? wall.doors : [],
              windows: tool == ArchitectTool.window ? wall.windows : [],
            ),
      ],
      columns: tool == ArchitectTool.column ? storey.columns : [],
      beams: tool == ArchitectTool.beam ? storey.beams : [],
      slabs: tool == ArchitectTool.slab ? storey.slabs : [],
      ceilings: tool == ArchitectTool.ceiling ? storey.ceilings : [],
      roofs: (tool == ArchitectTool.roof || tool == ArchitectTool.roofSlope)
          ? storey.roofs
          : [],
      pathways:
          (tool == ArchitectTool.pathway || tool == ArchitectTool.roofSlope)
          ? storey.pathways
          : [],
      openings: tool == ArchitectTool.opening ? storey.openings : [],
      stairs: tool == ArchitectTool.stair ? storey.stairs : [],
      dimensions: tool == ArchitectTool.dimension ? storey.dimensions : [],
      annotations: (tool == ArchitectTool.text || tool == ArchitectTool.leader)
          ? storey.annotations
          : [],
      elevationMarkers: tool == ArchitectTool.level
          ? storey.elevationMarkers
          : [],
      components: tool.usesComponent ? storey.components.where((c) =>
          c.isServiceComponent == (tool == ArchitectTool.services)).toList() : [],
      floorDrains: tool == ArchitectTool.floorDrain ? storey.floorDrains : [],
      decorativeElements: tool.isDecorativeTool
          ? storey.decorativeElements
          : [],
      zones: tool == ArchitectTool.zone
          ? storey.zones.where((z) => !z.isApartment).toList()
          : tool == ArchitectTool.apartment
          ? storey.zones.where((z) => z.isApartment).toList()
          : [],
      cadPrimitives: storey.cadPrimitives
          .where(
            (p) => switch (tool) {
              ArchitectTool.cadLine =>
                p.type == CadPrimitiveType.line ||
                    p.type == CadPrimitiveType.polyline,
              ArchitectTool.cadRect => p.type == CadPrimitiveType.rect,
              ArchitectTool.cadCircle => p.type == CadPrimitiveType.circle,
              ArchitectTool.cadArc => p.type == CadPrimitiveType.arc,
              ArchitectTool.mask => p.type == CadPrimitiveType.mask,
              ArchitectTool.spline => p.type == CadPrimitiveType.spline,
              ArchitectTool.cadEllipse => p.type == CadPrimitiveType.ellipse,
              ArchitectTool.hatch => p.type == CadPrimitiveType.hatch,
              _ => false,
            },
          )
          .toList(),
    );
    return hitTestElements(
      scoped,
      point,
      scale,
      gridAxes: gridAxes,
      dimensionStorey: storey,
      annotationProject: annotationProject,
      drawingViewKey: drawingViewKey,
    ).where(
      (id) =>
          (tool == ArchitectTool.wall ||
              !scoped.walls.any((w) => w.id == id)) &&
          (tool == ArchitectTool.roof ||
              !scoped.roofs.any((r) => r.id == id)) &&
          (tool == ArchitectTool.pathway ||
              !scoped.pathways.any((p) => p.id == id)),
    );
  }

  String? hitTestForTool(
    ArchitectStorey storey,
    Offset point,
    double scale,
    ArchitectTool tool, {
    List<StructuralGridAxis> gridAxes = const [],
    ArchitectProject? annotationProject,
    String? drawingViewKey,
  }) => hitTestElementsForTool(
    storey,
    point,
    scale,
    tool,
    gridAxes: gridAxes,
    annotationProject: annotationProject,
    drawingViewKey: drawingViewKey,
  ).firstOrNull;

  String? hitTestElement(
    ArchitectStorey storey,
    Offset point,
    double scale, {
    List<StructuralGridAxis> gridAxes = const [],
    ArchitectStorey? dimensionStorey,
    ArchitectProject? annotationProject,
    String? drawingViewKey,
  }) => hitTestElements(
    storey,
    point,
    scale,
    gridAxes: gridAxes,
    dimensionStorey: dimensionStorey,
    annotationProject: annotationProject,
    drawingViewKey: drawingViewKey,
  ).firstOrNull;

  Iterable<String> hitTestElements(
    ArchitectStorey storey,
    Offset point,
    double scale, {
    List<StructuralGridAxis> gridAxes = const [],
    ArchitectStorey? dimensionStorey,
    ArchitectProject? annotationProject,
    String? drawingViewKey,
    double tolerancePixels = 14,
  }) sync* {
    final tolerance = tolerancePixels / scale;

    // Check Columns
    for (final col in storey.columns) {
      if (col.containsPoint(point, tolerance: tolerance)) {
        yield col.id;
      }
    }

    // Check Hosted Windows
    for (final wall in storey.walls) {
      for (final win in wall.windows) {
        if (win.containsPoint(
          point,
          wallStart: wall.openingAxis(win.offsetRatio).$1,
          wallEnd: wall.openingAxis(win.offsetRatio).$2,
          wallThickness: wall.thickness,
          tolerance: tolerance,
          exteriorSign: wall.exteriorSign.toDouble(),
        )) {
          yield win.id;
        }
      }
      for (final door in wall.doors) {
        if (door.containsPoint(
          point,
          wallStart: wall.openingAxis(door.offsetRatio).$1,
          wallEnd: wall.openingAxis(door.offsetRatio).$2,
          wallThickness: wall.thickness,
          tolerance: tolerance,
        )) {
          yield door.id;
        }
      }
    }

    // Check Beams
    for (final beam in storey.beams) {
      final dist = _pointToSegmentDistance(
        point,
        beam.startPoint,
        beam.endPoint,
      );
      if (dist <= beam.width / 2.0 + tolerance) {
        yield beam.id;
      }
    }

    // Check Stairs
    for (final stair in storey.stairs) {
      if (stair.plan.contains(point, tolerance)) {
        yield stair.id;
      }
    }

    // Check Openings
    for (final op in storey.openings) {
      final boundary = op.boundary;
      if (boundary.length < 3) continue;
      final outline = Path()..addPolygon(boundary, true);
      if (!outline.getBounds().inflate(tolerance).contains(point)) continue;
      if (outline.contains(point) ||
          Iterable<int>.generate(boundary.length).any((i) =>
              _pointToSegmentDistance(
                point, boundary[i], boundary[(i + 1) % boundary.length],
              ) <= tolerance,
          )) {
        yield op.id;
      }
    }

    // Check Dimensions
    for (final dim in storey.dimensions) {
      if (dim.isCurved && dim.arc != null) {
        final arc = dim.arc!;
        final r = dim.arcRadius;
        final d = (point - arc.center).distance;
        final param = arc.parameter(point);
        if ((d - r).abs() <= tolerance && param >= -0.05 && param <= 1.05) {
          yield dim.id;
        }
        continue;
      }
      final tiers = ArchitectDimensionLayout.layoutTiers(
        dimension: dim,
        scale: scale,
        storey: dimensionStorey ?? storey,
        gridAxes: gridAxes,
        dimensionScale: annotationProject?.dimensionScale,
        document: annotationProject?.document,
        viewKey: drawingViewKey ?? 'plan:${storey.id}',
      );
      bool hit = false;
      for (final tier in tiers) {
        if (tier.strokes.any(
          (stroke) =>
              _pointToSegmentDistance(point, stroke.$1, stroke.$2) <= tolerance,
        )) {
          hit = true;
          break;
        }
      }
      if (hit) {
        yield dim.id;
      }
    }

    // Check Elevation Markers
    for (final el in storey.elevationMarkers) {
      if (ArchitectElementsPainterHelper.hitTestElevationMarker(
        el,
        point,
        storey: storey,
        project: annotationProject,
        tolerance: tolerance,
        renderScale: scale,
      )) {
        yield el.id;
      }
    }

    // Check Annotations
    final textTolerance = tolerancePixels <= 0
        ? 0.0
        : math.min(tolerance, 4.0 / scale);
    final leaderLineTolerance = tolerancePixels <= 0
        ? 0.0
        : math.max(textTolerance, tolerance);
    for (final ann in storey.annotations) {
      if (ArchitectAnnotationLayout.containsPoint(
        ann,
        point,
        project: annotationProject,
        renderScale: scale,
        tolerance: textTolerance,
        includeLeader: true,
        leaderTolerance: leaderLineTolerance,
      )) {
        yield ann.id;
      }
    }

    // Check CAD Primitives
    for (final prim in storey.cadPrimitives) {
      if (prim.type == CadPrimitiveType.line ||
          prim.type == CadPrimitiveType.polyline) {
        if (prim.isCurved && prim.arc != null) {
          final arc = prim.arc!;
          final d = (point - arc.center).distance;
          final param = arc.parameter(point);
          if ((d - arc.radius).abs() <= tolerance && param >= -0.05 && param <= 1.05) {
            yield prim.id;
          }
        } else {
          final points = prim.linePoints;
          for (var i = 1; i < points.length; i++) {
            if (_pointToSegmentDistance(point, points[i - 1], points[i]) <=
                tolerance) {
              yield prim.id;
              break;
            }
          }
        }
      } else if (prim.type == CadPrimitiveType.arc && prim.arc != null) {
        final arc = prim.arc!;
        final d = (point - arc.center).distance;
        final param = arc.parameter(point);
        if ((d - arc.radius).abs() <= tolerance && param >= -0.05 && param <= 1.05) {
          yield prim.id;
        }
      } else if (prim.type == CadPrimitiveType.spline) {
        if (ArchitectSplineGeometry.distanceToPoint(prim.linePoints, point, closed: prim.closed == true) <= tolerance) {
          yield prim.id;
        }
      } else if (prim.type == CadPrimitiveType.ellipse) {
        final ellipse = ArchitectEllipseGeometry.fromPrimitive(prim);
        if (ellipse.bounds.inflate(tolerance).contains(point) &&
            ellipse.distanceTo(point) <= tolerance) {
          yield prim.id;
        }
      } else if (prim.isPolygon) {
        final points = prim.polygonCorners;
        final path = ArchitectContour.path(points, prim.holes);
        if (path.contains(point)) yield prim.id;
        for (final ring in [points, ...prim.holes]) {
          for (var i = 0; i < ring.length; i++) {
            if (_pointToSegmentDistance(
                  point,
                  ring[i],
                  ring[(i + 1) % ring.length],
                ) <=
                tolerance) {
              yield prim.id;
            }
          }
        }
      } else if (prim.type == CadPrimitiveType.circle) {
        final rad = (prim.endPoint - prim.startPoint).distance;
        final d = (point - prim.startPoint).distance;
        if ((d - rad).abs() <= tolerance) yield prim.id;
      }
    }

    // Check Walls
    for (final wall in storey.walls) {
      if (ArchitectSpecialWallGeometry.containsPlanPoint(
        wall,
        storey.walls,
        point,
        tolerance: math.max(tolerance, 0.10),
      )) {
        yield wall.id;
      }
    }

    // Check Roofs & Slope Arrows (slope arrows sit above roof planes)
    for (final roof in storey.roofs.reversed) {
      for (final arrow in roof.slopeArrows.reversed) {
        if (ArchitectRoofPainterHelper.hitTestSlopeArrow(
          roof,
          arrow,
          point,
          tolerance: tolerance,
          scale: scale,
        )) {
          yield arrow.id;
        }
      }
    }
    final roofJunctions = ArchitectRoofJunctions.of(
      storey,
      project: annotationProject,
    );
    for (final roof in storey.roofs.reversed) {
      if (roofJunctions.footprint(roof).contains(point) ||
          _hitsInnerContour(roof.holes, point, tolerance) ||
          (annotationProject != null &&
              ArchitectRoofDrainageGeometry.build(
                    annotationProject,
                    storey,
                    roof,
                  )
                  .planPath(roof.drainage.gutterWidth, tolerance: tolerance)
                  .contains(point))) {
        yield roof.id;
      }
    }

    // Check Floor Drains: the grate or the outline, never the whole room.
    for (final drain in storey.floorDrains) {
      if (ArchitectFloorDrainGeometry.distanceToGrate(drain, point) <=
              tolerance ||
          ArchitectFloorDrainGeometry.boundaryDistance(drain, point) <=
              tolerance ||
          _hitsInnerContour(drain.holes, point, tolerance)) {
        yield drain.id;
      }
    }

    // Check Slabs
    for (final slab in storey.slabs) {
      if (slab.containsPoint(point) ||
          _hitsInnerContour(slab.holes, point, tolerance)) {
        yield slab.id;
      }
    }

    // Check Suspended Ceilings
    for (final ceiling in storey.ceilings) {
      if (ceiling.containsPoint(point) ||
          _hitsInnerContour(ceiling.holes, point, tolerance)) {
        yield ceiling.id;
      }
    }

      // Check Decorative Elements (when shown on plan)
    final showDecorAll = annotationProject?.showDecorativeOnPlan ?? false;
    for (final decor in storey.decorativeElements) {
      if (!decor.showOnPlan && !showDecorAll) continue;
      final fp = ArchitectDecorativeGeometry.planFootprintPath(decor);
      if (fp.contains(point) ||
          fp.getBounds().inflate(tolerance).contains(point)) {
        yield decor.id;
      }
    }

    // Check Landscape Elements (Vegetation, Site Fences, Pathways, Terrain)
    for (final veg in storey.vegetation) {
      if (veg.containsPoint(point, tolerance: tolerance)) {
        yield veg.id;
      }
    }
    for (final fence in storey.siteFences) {
      if (fence.containsPoint(point, tolerance: tolerance)) {
        yield fence.id;
      }
    }
    for (final path in storey.pathways.reversed) {
      for (final arrow in path.slopeArrows.reversed) {
        if (ArchitectRoofPainterHelper.hitTestPathwaySlopeArrow(
          path,
          arrow,
          point,
          tolerance: tolerance,
          project: annotationProject,
          scale: scale,
        )) {
          yield arrow.id;
        }
      }
      if (path.containsPoint(point, tolerance: tolerance)) {
        yield path.id;
      }
    }
    for (final street in storey.streets) {
      if (street.containsPoint(point, tolerance: tolerance)) {
        yield street.id;
      }
    }
    if (annotationProject != null && storey.isSite) {
      final parcel = storey.siteParcel;
      if (parcel != null && parcel.vertices.length >= 3) {
        final poly = parcel.vertices;
        for (var i = 0; i < poly.length; i++) {
          if (_pointToSegmentDistance(
                point,
                poly[i],
                poly[(i + 1) % poly.length],
              ) <=
              tolerance) {
            yield ArchitectSiteParcel.elementId;
            break;
          }
        }
      }
      for (final surface in [
        annotationProject.proposedTerrain,
        annotationProject.existingTerrain,
      ]) {
        for (final spot in surface.spots) {
          if ((spot.position - point).distance <= 0.40 + tolerance) {
            yield spot.id;
          }
        }
        for (final contour in surface.contours) {
          final pts = contour.resolvedPolyline(samplesPerSpan: 8);
          var hit = false;
          for (var i = 1; i < pts.length; i++) {
            if (_pointToSegmentDistance(point, pts[i - 1], pts[i]) <= tolerance) {
              hit = true;
              break;
            }
          }
          if (!hit && contour.closed && pts.length >= 3) {
            if (_pointToSegmentDistance(point, pts.last, pts.first) <= tolerance) {
              hit = true;
            }
          }
          if (hit) yield contour.id;
        }
        // A pad and its enclosing terrain both hit the filled footprint.
        // Offer the smaller, editable object before the enclosing terrain.
        for (final boundary in [
          ...surface.boundaries.reversed.where((b) => b.isFlatPad && !b.isHole),
          ...surface.boundaries.where((b) => !b.isFlatPad || b.isHole),
        ]) {
          final poly = boundary.polygon;
          if (boundary.containsPoint(point)) {
            yield boundary.id;
          } else {
            for (var i = 0; i < poly.length; i++) {
              if (_pointToSegmentDistance(
                    point,
                    poly[i],
                    poly[(i + 1) % poly.length],
                  ) <=
                  tolerance) {
                yield boundary.id;
                break;
              }
            }
          }
        }
      }
    }
  }

  // ===========================================================================
  // 13. ELEMENT DELETION
  // ===========================================================================

  static bool _hitsInnerContour(
    List<List<Offset>> holes,
    Offset point,
    double tolerance,
  ) {
    for (final ring in holes) {
      for (var i = 0; i < ring.length; i++) {
        if (_pointToSegmentDistance(
              point,
              ring[i],
              ring[(i + 1) % ring.length],
            ) <=
            tolerance)
          return true;
      }
    }
    return false;
  }

  ArchitectStorey deleteElementById(ArchitectStorey storey, String elementId) {
    return storey.copyWith(
      walls: storey.walls
          .map(
            (w) => w.copyWith(
              doors: w.doors.where((d) => d.id != elementId).toList(),
              windows: w.windows.where((win) => win.id != elementId).toList(),
            ),
          )
          .where((w) => w.id != elementId)
          .toList(),
      columns: storey.columns.where((c) => c.id != elementId).toList(),
      beams: storey.beams.where((b) => b.id != elementId).toList(),
      slabs: storey.slabs.where((s) => s.id != elementId).toList(),
      ceilings: storey.ceilings.where((c) => c.id != elementId).toList(),
      roofs: storey.roofs.where((r) => r.id != elementId).toList(),
      openings: storey.openings.where((o) => o.id != elementId).toList(),
      stairs: storey.stairs.where((s) => s.id != elementId).toList(),
      dimensions: storey.dimensions.where((d) => d.id != elementId).toList(),
      elevationMarkers: storey.elevationMarkers
          .where((e) => e.id != elementId)
          .toList(),
      annotations: storey.annotations.where((a) => a.id != elementId).toList(),
      floorDrains: storey.floorDrains.where((d) => d.id != elementId).toList(),
      decorativeElements: storey.decorativeElements
          .where((d) => d.id != elementId)
          .toList(),
      cadPrimitives: storey.cadPrimitives
          .where((c) => c.id != elementId)
          .toList(),
      components: storey.components.where((c) => c.id != elementId).toList(),
      zones: storey.zones.where((z) => z.id != elementId).toList(),
      pathways: storey.pathways.where((p) => p.id != elementId).toList(),
      streets: storey.streets.where((s) => s.id != elementId).toList(),
      vegetation: storey.vegetation.where((v) => v.id != elementId).toList(),
      siteFences: storey.siteFences.where((f) => f.id != elementId).toList(),
      clearSiteParcel:
          storey.isSite && elementId == ArchitectSiteParcel.elementId,
    );
  }

  // ===========================================================================
  // === SECTION: [SEC-02-TRANSFORMS] [TAG:ELEMENT_TRANSFORMS] Duplicate, rotate, flip and mirror ===
  // ===========================================================================

  (ArchitectStorey, String?) duplicateElementById(
    ArchitectStorey storey,
    String elementId, {
    Offset offset = const Offset(0.5, 0.5),
  }) {
    final newId = ArchitectElementId.next('copy');
    final stair = storey.stairs.where((s) => s.id == elementId).firstOrNull;
    if (stair != null) {
      final copy = const ArchitectStairEditingAdapter().translate(stair.copyWith(id: newId), offset);
      return (storey.copyWith(stairs: [...storey.stairs, copy]), newId);
    }

    final component = storey.components.where((c) => c.id == elementId).firstOrNull;
    if (component != null) {
      if (component.isLocked) return (storey, null);
      return (
        storey.copyWith(components: [
          ...storey.components,
          component.copyWith(id: newId, position: component.position + offset),
        ]),
        newId,
      );
    }

    final annotation = storey.annotations
        .where((a) => a.id == elementId)
        .firstOrNull;
    if (annotation != null) {
      return (
        storey.copyWith(
          annotations: [
            ...storey.annotations,
            annotation.copyWith(
              id: newId,
              position: annotation.position + offset,
            ),
          ],
        ),
        newId,
      );
    }
    final marker = storey.elevationMarkers
        .where((a) => a.id == elementId)
        .firstOrNull;
    if (marker != null) {
      return (
        storey.copyWith(
          elevationMarkers: [
            ...storey.elevationMarkers,
            marker.copyWith(
              id: newId,
              position: marker.position + offset,
              leaderAnchor: marker.leaderAnchor == null
                  ? null
                  : marker.leaderAnchor! + offset,
              elevation: marker.leaderAnchor == null
                  ? marker.elevation
                  : marker.elevation - offset.dy,
            ),
          ],
        ),
        newId,
      );
    }
    // 1. Column
    final colIndex = storey.columns.indexWhere((c) => c.id == elementId);
    if (colIndex != -1) {
      final col = storey.columns[colIndex];
      final newCol = const ArchitectColumnEditingAdapter().translate(
        col.copyWith(id: newId),
        offset,
      );
      return (storey.copyWith(columns: [...storey.columns, newCol]), newId);
    }

    // 2. Wall
    final wallIndex = storey.walls.indexWhere((w) => w.id == elementId);
    if (wallIndex != -1) {
      final wall = storey.walls[wallIndex];
      final clone = wall.copyWith(
        id: newId,
        doors: [
          for (final door in wall.doors)
            door.copyWith(
              id: ArchitectElementId.next('door'),
              wallId: newId,
              uuid: ArchitectElementId.next('UUID'),
            ),
        ],
        windows: [
          for (final window in wall.windows)
            window.copyWith(
              id: ArchitectElementId.next('window'),
              wallId: newId,
              uuid: ArchitectElementId.next('UUID'),
            ),
        ],
      );
      final newWall = const ArchitectWallEditingAdapter().translate(
        clone,
        offset,
      );
      return (storey.copyWith(walls: [...storey.walls, newWall]), newId);
    }

    // 3. Slab
    final slabIndex = storey.slabs.indexWhere((s) => s.id == elementId);
    if (slabIndex != -1) {
      final slab = storey.slabs[slabIndex];
      final newSlab = const ArchitectSlabEditingAdapter().translate(
        slab.copyWith(id: newId),
        offset,
      );
      return (storey.copyWith(slabs: [...storey.slabs, newSlab]), newId);
    }

    // 3a. Suspended Ceiling
    final ceilingIndex = storey.ceilings.indexWhere((c) => c.id == elementId);
    if (ceilingIndex != -1) {
      final ceiling = storey.ceilings[ceilingIndex];
      final newCeiling = const ArchitectCeilingEditingAdapter().translate(
        ceiling.copyWith(id: newId, isAutoBoundary: false),
        offset,
      );
      return (
        storey.copyWith(ceilings: [...storey.ceilings, newCeiling]),
        newId,
      );
    }

    // 3b. Roof & Slope Arrow
    final roofIndex = storey.roofs.indexWhere((r) => r.id == elementId);
    if (roofIndex != -1) {
      final roof = storey.roofs[roofIndex];
      final newRoof = const ArchitectRoofEditingAdapter().translate(
        roof.copyWith(id: newId),
        offset,
      );
      return (storey.copyWith(roofs: [...storey.roofs, newRoof]), newId);
    }
    for (var i = 0; i < storey.roofs.length; i++) {
      final roof = storey.roofs[i];
      final arrow = roof.slopeArrows
          .where((a) => a.id == elementId)
          .firstOrNull;
      if (arrow != null) {
        final copy = arrow.copyWith(id: newId, position: arrow.position + offset);
        final roofs = List<ArchitectRoofPlane>.from(storey.roofs);
        roofs[i] = roof.copyWith(slopeArrows: [...roof.slopeArrows, copy]);
        return (storey.copyWith(roofs: roofs), newId);
      }
    }
    for (var i = 0; i < storey.pathways.length; i++) {
      final path = storey.pathways[i];
      final arrow = path.slopeArrows
          .where((a) => a.id == elementId)
          .firstOrNull;
      if (arrow != null) {
        final copy = arrow.copyWith(id: newId, position: arrow.position + offset);
        final pathways = List<ArchitectPathway>.from(storey.pathways);
        pathways[i] = path.copyWith(slopeArrows: [...path.slopeArrows, copy]);
        return (storey.copyWith(pathways: pathways), newId);
      }
    }

    // 4. CAD Primitive
    final cadIndex = storey.cadPrimitives.indexWhere((c) => c.id == elementId);
    if (cadIndex != -1) {
      final prim = storey.cadPrimitives[cadIndex];
      final newPrim = const ArchitectCadEditingAdapter().translate(
        prim.copyWith(id: newId),
        offset,
      );
      return (
        storey.copyWith(cadPrimitives: [...storey.cadPrimitives, newPrim]),
        newId,
      );
    }

    // 5. Zone
    final zoneIndex = storey.zones.indexWhere((z) => z.id == elementId);
    if (zoneIndex != -1) {
      final zone = storey.zones[zoneIndex];
      final newZone = const ArchitectZoneEditingAdapter().translate(
        zone.copyWith(
          id: newId,
          isAutoBoundary: false,
          clearScheduleOrigin: true,
        ),
        offset,
      );
      return (storey.copyWith(zones: [...storey.zones, newZone]), newId);
    }

    // 6. Beam
    final beamIndex = storey.beams.indexWhere((b) => b.id == elementId);
    if (beamIndex != -1) {
      final beam = storey.beams[beamIndex];
      final newBeam = const ArchitectBeamEditingAdapter().translate(
        beam.copyWith(id: newId),
        offset,
      );
      return (storey.copyWith(beams: [...storey.beams, newBeam]), newId);
    }

    // 7. Decorative Element
    final decorIndex = storey.decorativeElements.indexWhere(
      (d) => d.id == elementId,
    );
    if (decorIndex != -1) {
      final decor = storey.decorativeElements[decorIndex];
      final newDecor = decor
          .copyWith(id: newId, clearHostWallId: true)
          .translatedInPlan(offset);
      return (
        storey.copyWith(
          decorativeElements: [...storey.decorativeElements, newDecor],
        ),
        newId,
      );
    }

    return (storey, null);
  }

  ArchitectStorey rotateElementById(ArchitectStorey storey, String elementId) {
    for (var i = 0; i < storey.roofs.length; i++) {
      final roof = storey.roofs[i];
      if (roof.slopeArrows.any((a) => a.id == elementId)) {
        final roofs = List<ArchitectRoofPlane>.from(storey.roofs);
        roofs[i] = roof.copyWith(
          slopeArrows: [
            for (final arrow in roof.slopeArrows)
              arrow.id == elementId
                  ? arrow.copyWith(
                      direction: arrow.direction == RoofSlopeDirection.downslope
                          ? RoofSlopeDirection.upslope
                          : RoofSlopeDirection.downslope,
                    )
                  : arrow,
          ],
        );
        return storey.copyWith(roofs: roofs);
      }
    }
    for (var i = 0; i < storey.pathways.length; i++) {
      final path = storey.pathways[i];
      if (path.slopeArrows.any((a) => a.id == elementId)) {
        final pathways = List<ArchitectPathway>.from(storey.pathways);
        pathways[i] = path.copyWith(
          slopeArrows: [
            for (final arrow in path.slopeArrows)
              arrow.id == elementId
                  ? arrow.copyWith(
                      direction: arrow.direction == RoofSlopeDirection.downslope
                          ? RoofSlopeDirection.upslope
                          : RoofSlopeDirection.downslope,
                    )
                  : arrow,
          ],
        );
        return storey.copyWith(pathways: pathways);
      }
    }
    if (storey.stairs.any((s) => s.id == elementId)) {
      return storey.copyWith(stairs: [for (final s in storey.stairs)
        s.id == elementId ? const ArchitectStairEditingAdapter().rotate(s, math.pi / 2) : s]);
    }
    if (storey.annotations.any((a) => a.id == elementId)) {
      return storey.copyWith(
        annotations: [
          for (final a in storey.annotations)
            a.id == elementId
                ? a.copyWith(rotationDeg: (a.rotationDeg + 90) % 360)
                : a,
        ],
      );
    }
    // 1. Column (rotate 90 degrees)
    final colIndex = storey.columns.indexWhere((c) => c.id == elementId);
    if (colIndex != -1) {
      final col = storey.columns[colIndex];
      final newCols = List<ArchitectColumn>.from(storey.columns);
      newCols[colIndex] = const ArchitectColumnEditingAdapter().rotate(
        col,
        math.pi / 2,
      );
      return storey.copyWith(columns: newCols);
    }

    final beamIndex = storey.beams.indexWhere((b) => b.id == elementId);
    if (beamIndex != -1) {
      final beams = List<ArchitectBeam>.from(storey.beams);
      beams[beamIndex] = const ArchitectBeamEditingAdapter().rotate(
        beams[beamIndex],
        math.pi / 2,
      );
      return storey.copyWith(beams: beams);
    }

    // 2. Wall (rotate 90 degrees around center)
    final wallIndex = storey.walls.indexWhere((w) => w.id == elementId);
    if (wallIndex != -1) {
      final wall = storey.walls[wallIndex];
      final mid = (wall.startPoint + wall.endPoint) / 2;
      final delta = wall.endPoint - wall.startPoint;
      final perp = Offset(-delta.dy, delta.dx) / 2;
      final newWalls = List<ArchitectWall>.from(storey.walls);
      newWalls[wallIndex] = wall.copyWith(
        startPoint: mid - perp,
        endPoint: mid + perp,
      );
      return storey.copyWith(walls: newWalls);
    }

    // 3. Slab (rotate 90 degrees around centroid)
    final slabIndex = storey.slabs.indexWhere((s) => s.id == elementId);
    if (slabIndex != -1) {
      final slab = storey.slabs[slabIndex];
      if (slab.polygon.isNotEmpty) {
        final center =
            slab.polygon.reduce((a, b) => a + b) /
            slab.polygon.length.toDouble();
        final rotatedPoly = slab.polygon.map((p) {
          final rel = p - center;
          return center + Offset(-rel.dy, rel.dx);
        }).toList();
        final newSlabs = List<ArchitectSlab>.from(storey.slabs);
        newSlabs[slabIndex] = slab.copyWith(
          polygon: rotatedPoly,
          holes: ArchitectContour.transform(slab.holes, (p) {
            final d = p - center;
            return center + Offset(-d.dy, d.dx);
          }),
          slopeDirection: slab.slopeDirection == null
              ? null
              : slab.slopeDirection! + math.pi / 2,
        );
        return storey.copyWith(slabs: newSlabs);
      }
    }

    // 3a. Suspended Ceiling (rotate 90 degrees around centroid)
    final ceilingIndex = storey.ceilings.indexWhere((c) => c.id == elementId);
    if (ceilingIndex != -1) {
      final ceiling = storey.ceilings[ceilingIndex];
      if (ceiling.polygon.isNotEmpty) {
        final center =
            ceiling.polygon.reduce((a, b) => a + b) /
            ceiling.polygon.length.toDouble();
        Offset rot(Offset p) {
          final rel = p - center;
          return center + Offset(-rel.dy, rel.dx);
        }

        final newCeilings = List<ArchitectSuspendedCeiling>.from(
          storey.ceilings,
        );
        newCeilings[ceilingIndex] = ceiling.copyWith(
          polygon: ceiling.polygon.map(rot).toList(),
          holes: ArchitectContour.transform(ceiling.holes, rot),
          gridOrigin: ceiling.gridOrigin == null
              ? null
              : rot(ceiling.gridOrigin!),
          gridAngle: ceiling.gridAngle + math.pi / 2,
          isAutoBoundary: false,
        );
        return storey.copyWith(ceilings: newCeilings);
      }
    }

    // 3b. Roof (rotate 90 degrees around centroid)
    final roofIndex = storey.roofs.indexWhere((r) => r.id == elementId);
    if (roofIndex != -1) {
      final roof = storey.roofs[roofIndex];
      if (roof.points.isNotEmpty) {
        final center = roof.centroid;
        final rotatedPts = roof.points.map((p) {
          final rel = p - center;
          return center + Offset(-rel.dy, rel.dx);
        }).toList();
        final newRoofs = List<ArchitectRoofPlane>.from(storey.roofs);
        newRoofs[roofIndex] = roof.copyWith(
          points: rotatedPts,
          holes: ArchitectContour.transform(roof.holes, (p) {
            final d = p - center;
            return center + Offset(-d.dy, d.dx);
          }),
        );
        return storey.copyWith(roofs: newRoofs);
      }
    }

    // 4. CAD Primitive
    final cadIndex = storey.cadPrimitives.indexWhere((c) => c.id == elementId);
    if (cadIndex != -1) {
      final prim = storey.cadPrimitives[cadIndex];
      final mid = (prim.startPoint + prim.endPoint) / 2;
      final delta = prim.endPoint - prim.startPoint;
      final perp = Offset(-delta.dy, delta.dx) / 2;
      final newCad = List<ArchitectCadPrimitive>.from(storey.cadPrimitives);
      newCad[cadIndex] = prim.copyWith(
        holes: ArchitectContour.transform(prim.holes, (p) {
          final d = p - mid;
          return mid + Offset(-d.dy, d.dx);
        }),
        polygon: prim.polygon?.map((p) {
          final d = p - mid;
          return mid + Offset(-d.dy, d.dx);
        }).toList(),
        startPoint: mid - perp,
        endPoint: mid + perp,
      );
      return storey.copyWith(cadPrimitives: newCad);
    }

    final decorIndex = storey.decorativeElements.indexWhere(
      (d) => d.id == elementId,
    );
    if (decorIndex != -1) {
      final decor = storey.decorativeElements[decorIndex];
      final newDecor = List<ArchitectDecorativeElement>.from(
        storey.decorativeElements,
      );
      newDecor[decorIndex] = decor
          .copyWith(clearHostWallId: true)
          .rotatedInPlan(decor.origin, math.pi / 2);
      return storey.copyWith(decorativeElements: newDecor);
    }

    return storey;
  }

  ArchitectStorey flipElementById(ArchitectStorey storey, String elementId) {
    for (var i = 0; i < storey.roofs.length; i++) {
      final roof = storey.roofs[i];
      if (roof.slopeArrows.any((a) => a.id == elementId)) {
        final roofs = List<ArchitectRoofPlane>.from(storey.roofs);
        roofs[i] = roof.copyWith(
          slopeArrows: [
            for (final arrow in roof.slopeArrows)
              arrow.id == elementId
                  ? arrow.copyWith(
                      direction: arrow.direction == RoofSlopeDirection.downslope
                          ? RoofSlopeDirection.upslope
                          : RoofSlopeDirection.downslope,
                    )
                  : arrow,
          ],
        );
        return storey.copyWith(roofs: roofs);
      }
    }
    for (var i = 0; i < storey.pathways.length; i++) {
      final path = storey.pathways[i];
      if (path.slopeArrows.any((a) => a.id == elementId)) {
        final pathways = List<ArchitectPathway>.from(storey.pathways);
        pathways[i] = path.copyWith(
          slopeArrows: [
            for (final arrow in path.slopeArrows)
              arrow.id == elementId
                  ? arrow.copyWith(
                      direction: arrow.direction == RoofSlopeDirection.downslope
                          ? RoofSlopeDirection.upslope
                          : RoofSlopeDirection.downslope,
                    )
                  : arrow,
          ],
        );
        return storey.copyWith(pathways: pathways);
      }
    }
    // 1. Door
    for (var w = 0; w < storey.walls.length; w++) {
      final wall = storey.walls[w];
      final dIdx = wall.doors.indexWhere((d) => d.id == elementId);
      if (dIdx != -1) {
        final door = wall.doors[dIdx];
        final newDoors = List<ArchitectDoor>.from(wall.doors);
        newDoors[dIdx] = door.copyWith(isHingeLeft: !door.isHingeLeft);
        final newWalls = List<ArchitectWall>.from(storey.walls);
        newWalls[w] = wall.copyWith(doors: newDoors);
        return storey.copyWith(walls: newWalls);
      }
    }

    // 1.1 Window
    for (var w = 0; w < storey.walls.length; w++) {
      final wall = storey.walls[w];
      final winIdx = wall.windows.indexWhere((win) => win.id == elementId);
      if (winIdx != -1) {
        final win = wall.windows[winIdx];
        final newWindows = List<ArchitectWindow>.from(wall.windows);
        newWindows[winIdx] = win.copyWith(isFlipped: !win.isFlipped);
        final newWalls = List<ArchitectWall>.from(storey.walls);
        newWalls[w] = wall.copyWith(windows: newWindows);
        return storey.copyWith(walls: newWalls);
      }
    }

    // 2. Wall
    final wallIndex = storey.walls.indexWhere((w) => w.id == elementId);
    if (wallIndex != -1) {
      final wall = storey.walls[wallIndex];
      final newWalls = List<ArchitectWall>.from(storey.walls);
      newWalls[wallIndex] = wall.copyWith(
        startPoint: wall.endPoint,
        endPoint: wall.startPoint,
        arcBulge: -wall.arcBulge,
        doors: [
          for (final d in wall.doors)
            d.copyWith(
              offsetRatio: 1 - d.offsetRatio,
              isHingeLeft: !d.isHingeLeft,
            ),
        ],
        windows: [
          for (final w in wall.windows)
            w.copyWith(offsetRatio: 1 - w.offsetRatio),
        ],
      );
      return storey.copyWith(walls: newWalls);
    }

    // 3. Stair (flip turn direction)
    final stairIndex = storey.stairs.indexWhere((s) => s.id == elementId);
    if (stairIndex != -1) {
      final stair = storey.stairs[stairIndex];
      final d = stair.design;
      if (d == null) return storey;
      final newStairs = List<ArchitectStair>.from(storey.stairs);
      newStairs[stairIndex] = stair.copyWith(
        design: d.copyWith(turnLeft: !d.turnLeft),
      );
      return storey.copyWith(stairs: newStairs);
    }

    return storey;
  }

  (ArchitectStorey, List<String>) duplicateElementsByIds(
    ArchitectStorey storey,
    Set<String> elementIds, {
    Offset offset = const Offset(0.5, 0.5),
    bool copyGroups = true,
    Map<String, String>? copiedIds,
  }) {
    var currentStorey = storey;
    final newIds = <String>[];
    final copied = <String, String>{};
    for (final id in elementIds) {
      final (updated, copyId) = duplicateElementById(
        currentStorey,
        id,
        offset: offset,
      );
      if (copyId != null) {
        currentStorey = updated;
        newIds.add(copyId);
        copied[id] = copyId;
        copiedIds?[id] = copyId;
      }
    }
    if (copyGroups) {
      currentStorey = currentStorey.copyWith(
        groups: [
          ...currentStorey.groups,
          ...ArchitectElementGroup.copies(
            storey.groups,
            copied,
            () => ArchitectElementId.next('group'),
          ),
        ],
      );
    }
    return (currentStorey, newIds);
  }

  ArchitectStorey rotateElementsByIds(
    ArchitectStorey storey,
    Set<String> elementIds, {
    Offset? origin,
  }) {
    if (origin != null) {
      final (first, _) = mirrorElementsByIds(
        storey,
        elementIds,
        origin: origin,
        direction: const Offset(1, 0),
      );
      return mirrorElementsByIds(
        first,
        elementIds,
        origin: origin,
        direction: const Offset(1, 1),
      ).$1;
    }
    var currentStorey = storey;
    for (final id in elementIds) {
      currentStorey = rotateElementById(currentStorey, id);
    }
    return currentStorey;
  }

  ArchitectStorey flipElementsByIds(
    ArchitectStorey storey,
    Set<String> elementIds,
  ) {
    var currentStorey = storey;
    for (final id in elementIds) {
      currentStorey = flipElementById(currentStorey, id);
    }
    return currentStorey;
  }

  // --- SUBSECTION: [TAG:ELEMENT_MIRROR] Model-space reflection and local handedness ---
  (ArchitectStorey, String?) mirrorElementById(
    ArchitectStorey storey,
    String elementId, {
    required Offset origin,
    required Offset direction,
    bool isDuplicate = false,
    String? newId,
  }) {
    if (direction.distanceSquared < 1e-12) return (storey, null);
    final targetId = isDuplicate
        ? (newId ?? ArchitectElementId.next('mirror'))
        : elementId;

    // 1. Column
    final colIndex = storey.columns.indexWhere((c) => c.id == elementId);
    if (colIndex != -1) {
      final col = storey.columns[colIndex];
      final newPos = BimTransform2D.mirror(col.position, origin, direction);
      final rad = col.rotationDeg * math.pi / 180;
      final u = Offset(math.cos(rad), math.sin(rad));
      final mu = BimTransform2D.mirror(u, Offset.zero, direction);
      final newRot = (math.atan2(mu.dy, mu.dx) * 180 / math.pi) % 360;
      final newCol = col.copyWith(
        id: targetId,
        position: newPos,
        rotationDeg: newRot < 0 ? newRot + 360 : newRot,
        label: isDuplicate ? nextColumnLabel(storey.columns) : col.label,
      );
      if (isDuplicate) {
        return (
          storey.copyWith(columns: [...storey.columns, newCol]),
          targetId,
        );
      } else {
        final cols = List<ArchitectColumn>.from(storey.columns);
        cols[colIndex] = newCol;
        return (storey.copyWith(columns: cols), targetId);
      }
    }

    // 2. Wall
    final wallIndex = storey.walls.indexWhere((w) => w.id == elementId);
    if (wallIndex != -1) {
      final wall = storey.walls[wallIndex];
      final newStart = BimTransform2D.mirror(
        wall.startPoint,
        origin,
        direction,
      );
      final newEnd = BimTransform2D.mirror(wall.endPoint, origin, direction);
      final newDoors = [
        for (final d in wall.doors)
          d.copyWith(
            id: isDuplicate ? '${targetId}_door_${d.id}' : d.id,
            wallId: targetId,
            uuid: isDuplicate ? '${targetId}_uuid_${d.uuid}' : d.uuid,
            openInward: !d.openInward,
            specId: ArchitectDoor.updateSpecIdHanding(
              specId: d.specId,
              isHingeLeft: d.isHingeLeft,
              openInward: !d.openInward,
            ),
          ),
      ];
      final newWindows = [
        for (final w in wall.windows)
          w.copyWith(
            id: isDuplicate ? '${targetId}_window_${w.id}' : w.id,
            wallId: targetId,
            uuid: isDuplicate ? '${targetId}_uuid_${w.uuid}' : w.uuid,
          ),
      ];
      final newWall = wall.copyWith(
        id: targetId,
        startPoint: newStart,
        endPoint: newEnd,
        arcBulge: -wall.arcBulge,
        referenceLine: switch (wall.referenceLine) {
          WallReferenceLine.left => WallReferenceLine.right,
          WallReferenceLine.right => WallReferenceLine.left,
          _ => wall.referenceLine,
        },
        tiltAngle: wall.tiltAngle == null ? null : -wall.tiltAngle!,
        exteriorSide: wall.exteriorSide == WallExteriorSide.left
            ? WallExteriorSide.right
            : WallExteriorSide.left,
        doors: newDoors,
        windows: newWindows,
      );
      if (isDuplicate) {
        return (storey.copyWith(walls: [...storey.walls, newWall]), targetId);
      } else {
        final walls = List<ArchitectWall>.from(storey.walls);
        walls[wallIndex] = newWall;
        return (storey.copyWith(walls: walls), targetId);
      }
    }

    // 3. Beam
    final beamIndex = storey.beams.indexWhere((b) => b.id == elementId);
    if (beamIndex != -1) {
      final beam = storey.beams[beamIndex];
      final newBeam = beam.copyWith(
        id: targetId,
        startPoint: BimTransform2D.mirror(beam.startPoint, origin, direction),
        endPoint: BimTransform2D.mirror(beam.endPoint, origin, direction),
      );
      if (isDuplicate) {
        return (storey.copyWith(beams: [...storey.beams, newBeam]), targetId);
      } else {
        final beams = List<ArchitectBeam>.from(storey.beams);
        beams[beamIndex] = newBeam;
        return (storey.copyWith(beams: beams), targetId);
      }
    }

    // 4. Slab
    final slabIndex = storey.slabs.indexWhere((s) => s.id == elementId);
    if (slabIndex != -1) {
      final slab = storey.slabs[slabIndex];
      final newPoly = [
        for (final p in slab.polygon)
          BimTransform2D.mirror(p, origin, direction),
      ].reversed.toList();
      double? newSlope;
      if (slab.slopeDirection != null) {
        final su = Offset(
          math.cos(slab.slopeDirection!),
          math.sin(slab.slopeDirection!),
        );
        final mu = BimTransform2D.mirror(su, Offset.zero, direction);
        newSlope = math.atan2(mu.dy, mu.dx);
      }
      final newSlab = slab.copyWith(
        id: targetId,
        polygon: newPoly,
        bulges: ArchitectMirrorGeometry.reversedBulges(
          slab.bulges,
          slab.polygon.length,
        ),
        holes: ArchitectContour.transform(
          slab.holes,
          (p) => BimTransform2D.mirror(p, origin, direction),
        ),
        slopeDirection: newSlope,
      );
      if (isDuplicate) {
        return (storey.copyWith(slabs: [...storey.slabs, newSlab]), targetId);
      } else {
        final slabs = List<ArchitectSlab>.from(storey.slabs);
        slabs[slabIndex] = newSlab;
        return (storey.copyWith(slabs: slabs), targetId);
      }
    }

    // 4a. Suspended Ceiling
    final ceilingIndex = storey.ceilings.indexWhere((c) => c.id == elementId);
    if (ceilingIndex != -1) {
      final ceiling = storey.ceilings[ceilingIndex];
      final newPoly = [
        for (final p in ceiling.polygon)
          BimTransform2D.mirror(p, origin, direction),
      ].reversed.toList();
      final axisAngle = math.atan2(direction.dy, direction.dx);
      final newGridAngle = 2 * axisAngle - ceiling.gridAngle;
      final newCeiling = ceiling.copyWith(
        id: targetId,
        polygon: newPoly,
        bulges: ArchitectMirrorGeometry.reversedBulges(
          ceiling.bulges,
          ceiling.polygon.length,
        ),
        holes: ArchitectContour.transform(
          ceiling.holes,
          (p) => BimTransform2D.mirror(p, origin, direction),
        ),
        gridOrigin: ceiling.gridOrigin == null
            ? null
            : BimTransform2D.mirror(ceiling.gridOrigin!, origin, direction),
        gridAngle: newGridAngle,
        isAutoBoundary: false,
      );
      if (isDuplicate) {
        return (
          storey.copyWith(ceilings: [...storey.ceilings, newCeiling]),
          targetId,
        );
      } else {
        final ceilings = List<ArchitectSuspendedCeiling>.from(storey.ceilings);
        ceilings[ceilingIndex] = newCeiling;
        return (storey.copyWith(ceilings: ceilings), targetId);
      }
    }

    // 5. Roof
    final roofIndex = storey.roofs.indexWhere((r) => r.id == elementId);
    if (roofIndex != -1) {
      final roof = storey.roofs[roofIndex];
      final newPoints = [
        for (final p in roof.points)
          BimTransform2D.mirror(p, origin, direction),
      ].reversed.toList();
      final n = roof.points.length;
      final newEaves = n > 0 ? (n - 2 - roof.eavesEdgeIndex) % n : 0;
      final safeEaves = newEaves < 0 ? newEaves + n : newEaves;
      final (eavesStart, eavesEnd) = ArchitectRoofDrainageGeometry.eaves(roof);
      final eavesLength = (eavesEnd - eavesStart).distance;
      final newRoof = roof.copyWith(
        id: targetId,
        points: newPoints,
        holes: ArchitectContour.transform(
          roof.holes,
          (p) => BimTransform2D.mirror(p, origin, direction),
        ),
        eavesEdgeIndex: safeEaves,
        slopeArrows: [
          for (final arrow in roof.slopeArrows)
            arrow.copyWith(
              id: isDuplicate ? '${targetId}_arrow_${arrow.id}' : arrow.id,
              roofPlaneId: targetId,
              position: BimTransform2D.mirror(arrow.position, origin, direction),
            ),
        ],
        drainage: roof.drainage.copyWith(
          downpipes: [
            for (final pipe in roof.drainage.downpipes)
              pipe.copyWith(
                offset: pipe.offset <= eavesLength
                    ? eavesLength - pipe.offset
                    : pipe.offset,
              ),
          ],
        ),
      );
      if (isDuplicate) {
        return (storey.copyWith(roofs: [...storey.roofs, newRoof]), targetId);
      } else {
        final roofs = List<ArchitectRoofPlane>.from(storey.roofs);
        roofs[roofIndex] = newRoof;
        return (storey.copyWith(roofs: roofs), targetId);
      }
    }

    // 6. Zone
    final zoneIndex = storey.zones.indexWhere((z) => z.id == elementId);
    if (zoneIndex != -1) {
      final zone = storey.zones[zoneIndex];
      if (zone.isAutoBoundary) return (storey, null);
      final newPoly = [
        for (final p in zone.polygon)
          BimTransform2D.mirror(p, origin, direction),
      ].reversed.toList();
      final newZone = zone.copyWith(
        id: targetId,
        polygon: newPoly,
        seedPoint: zone.seedPoint == null
            ? null
            : BimTransform2D.mirror(zone.seedPoint!, origin, direction),
        scheduleOrigin: zone.scheduleOrigin == null
            ? null
            : BimTransform2D.mirror(zone.scheduleOrigin!, origin, direction),
        clearScheduleOrigin: isDuplicate,
      );
      if (isDuplicate) {
        return (storey.copyWith(zones: [...storey.zones, newZone]), targetId);
      } else {
        final zones = List<ArchitectZone>.from(storey.zones);
        zones[zoneIndex] = newZone;
        return (storey.copyWith(zones: zones), targetId);
      }
    }

    // 7. Opening
    final openingIndex = storey.openings.indexWhere((o) => o.id == elementId);
    if (openingIndex != -1) {
      final opening = storey.openings[openingIndex];
      final newBoundary = [
        for (final p in opening.boundary)
          BimTransform2D.mirror(p, origin, direction),
      ].reversed.toList();
      final newOpening = opening.copyWith(id: targetId, boundary: newBoundary);
      if (isDuplicate) {
        return (
          storey.copyWith(openings: [...storey.openings, newOpening]),
          targetId,
        );
      } else {
        final openings = List<ArchitectOpening>.from(storey.openings);
        openings[openingIndex] = newOpening;
        return (storey.copyWith(openings: openings), targetId);
      }
    }

    // 8. Stair
    final stairIndex = storey.stairs.indexWhere((s) => s.id == elementId);
    if (stairIndex != -1) {
      final stair = storey.stairs[stairIndex];
      final newStair = stair.copyWith(
        id: targetId,
        startPoint: BimTransform2D.mirror(stair.startPoint, origin, direction),
        endPoint: BimTransform2D.mirror(stair.endPoint, origin, direction),
        design: stair.design?.copyWith(turnLeft: !stair.design!.turnLeft),
      );
      if (isDuplicate) {
        return (
          storey.copyWith(stairs: [...storey.stairs, newStair]),
          targetId,
        );
      } else {
        final stairs = List<ArchitectStair>.from(storey.stairs);
        stairs[stairIndex] = newStair;
        return (storey.copyWith(stairs: stairs), targetId);
      }
    }

    // 9. Dimension
    final dimIndex = storey.dimensions.indexWhere((d) => d.id == elementId);
    if (dimIndex != -1) {
      final dim = storey.dimensions[dimIndex];
      final newDim = dim.copyWith(
        id: targetId,
        startPoint: BimTransform2D.mirror(dim.startPoint, origin, direction),
        endPoint: BimTransform2D.mirror(dim.endPoint, origin, direction),
        offsetDistance: -dim.offsetDistance,
        exteriorOnPositiveSide: switch (dim.exteriorOnPositiveSide) {
          final side? => !side,
          null => null,
        },
        arcBulge: -dim.arcBulge,
        direction: dim.direction == null
            ? null
            : BimTransform2D.mirror(dim.direction!, Offset.zero, direction),
        anchors: [
          for (final a in dim.anchors)
            a.at(BimTransform2D.mirror(a.point, origin, direction)),
        ],
      );
      if (isDuplicate) {
        return (
          storey.copyWith(dimensions: [...storey.dimensions, newDim]),
          targetId,
        );
      } else {
        final dims = List<ArchitectDimension>.from(storey.dimensions);
        dims[dimIndex] = newDim;
        return (storey.copyWith(dimensions: dims), targetId);
      }
    }

    // 10. Annotation
    final annIndex = storey.annotations.indexWhere((a) => a.id == elementId);
    if (annIndex != -1) {
      final ann = storey.annotations[annIndex];
      final newAnn = ann.copyWith(
        id: targetId,
        position: BimTransform2D.mirror(ann.position, origin, direction),
        leaderArrowPoint: ann.leaderArrowPoint == null
            ? null
            : BimTransform2D.mirror(ann.leaderArrowPoint!, origin, direction),
        leaderLandingPoint: ann.leaderLandingPoint == null
            ? null
            : BimTransform2D.mirror(ann.leaderLandingPoint!, origin, direction),
        rotationDeg:
            (2 * math.atan2(direction.dy, direction.dx) * 180 / math.pi -
                ann.rotationDeg) %
            360,
      );
      if (isDuplicate) {
        return (
          storey.copyWith(annotations: [...storey.annotations, newAnn]),
          targetId,
        );
      } else {
        final anns = List<ArchitectAnnotation>.from(storey.annotations);
        anns[annIndex] = newAnn;
        return (storey.copyWith(annotations: anns), targetId);
      }
    }

    // 11. Elevation Marker
    final elevIndex = storey.elevationMarkers.indexWhere(
      (e) => e.id == elementId,
    );
    if (elevIndex != -1) {
      final elev = storey.elevationMarkers[elevIndex];
      final anchor = elev.leaderAnchor;
      final reflectedAnchor = anchor == null
          ? null
          : BimTransform2D.mirror(anchor, origin, direction);
      final newElev = elev.copyWith(
        id: targetId,
        position: BimTransform2D.mirror(elev.position, origin, direction),
        leaderAnchor: reflectedAnchor,
        elevation: anchor == null
            ? elev.elevation
            : elev.elevation + anchor.dy - reflectedAnchor!.dy,
      );
      if (isDuplicate) {
        return (
          storey.copyWith(
            elevationMarkers: [...storey.elevationMarkers, newElev],
          ),
          targetId,
        );
      } else {
        final elevs = List<ArchitectElevationMarker>.from(
          storey.elevationMarkers,
        );
        elevs[elevIndex] = newElev;
        return (storey.copyWith(elevationMarkers: elevs), targetId);
      }
    }

    // 11b. Roof Slope Arrow
    for (var i = 0; i < storey.roofs.length; i++) {
      final roof = storey.roofs[i];
      final aIdx = roof.slopeArrows.indexWhere((a) => a.id == elementId);
      if (aIdx != -1) {
        final arrow = roof.slopeArrows[aIdx];
        final mirrored = arrow.copyWith(
          id: targetId,
          position: BimTransform2D.mirror(arrow.position, origin, direction),
        );
        final roofs = List<ArchitectRoofPlane>.from(storey.roofs);
        final nextArrows = isDuplicate
            ? [...roof.slopeArrows, mirrored]
            : [
                for (var j = 0; j < roof.slopeArrows.length; j++)
                  if (j == aIdx) mirrored else roof.slopeArrows[j],
              ];
        roofs[i] = roof.copyWith(slopeArrows: nextArrows);
        return (storey.copyWith(roofs: roofs), targetId);
      }
    }
    for (var i = 0; i < storey.pathways.length; i++) {
      final path = storey.pathways[i];
      final aIdx = path.slopeArrows.indexWhere((a) => a.id == elementId);
      if (aIdx != -1) {
        final arrow = path.slopeArrows[aIdx];
        final mirrored = arrow.copyWith(
          id: targetId,
          position: BimTransform2D.mirror(arrow.position, origin, direction),
        );
        final pathways = List<ArchitectPathway>.from(storey.pathways);
        final nextArrows = isDuplicate
            ? [...path.slopeArrows, mirrored]
            : [
                for (var j = 0; j < path.slopeArrows.length; j++)
                  if (j == aIdx) mirrored else path.slopeArrows[j],
              ];
        pathways[i] = path.copyWith(slopeArrows: nextArrows);
        return (storey.copyWith(pathways: pathways), targetId);
      }
    }

    // 12. CAD Primitive
    final cadIndex = storey.cadPrimitives.indexWhere((c) => c.id == elementId);
    if (cadIndex != -1) {
      final prim = storey.cadPrimitives[cadIndex];
      final newPrim = ArchitectMirrorGeometry.cad(
        prim,
        id: targetId,
        origin: origin,
        direction: direction,
      );
      if (isDuplicate) {
        return (
          storey.copyWith(cadPrimitives: [...storey.cadPrimitives, newPrim]),
          targetId,
        );
      } else {
        final cads = List<ArchitectCadPrimitive>.from(storey.cadPrimitives);
        cads[cadIndex] = newPrim;
        return (storey.copyWith(cadPrimitives: cads), targetId);
      }
    }

    // 13. Decorative Element
    final decorIndex = storey.decorativeElements.indexWhere(
      (d) => d.id == elementId,
    );
    if (decorIndex != -1) {
      final decor = storey.decorativeElements[decorIndex];
      final newDecor = decor
          .copyWith(id: targetId, clearHostWallId: true)
          .mirroredInPlan(origin, origin + direction);
      if (isDuplicate) {
        return (
          storey.copyWith(
            decorativeElements: [...storey.decorativeElements, newDecor],
          ),
          targetId,
        );
      } else {
        final decors = List<ArchitectDecorativeElement>.from(
          storey.decorativeElements,
        );
        decors[decorIndex] = newDecor;
        return (storey.copyWith(decorativeElements: decors), targetId);
      }
    }

    if (storey.isSite &&
        elementId == ArchitectSiteParcel.elementId &&
        storey.siteParcel != null &&
        !isDuplicate) {
      final mirrored = storey.siteParcel!.transformed(
        (p) => BimTransform2D.mirror(p, origin, direction),
      );
      return (
        storey.copyWith(siteParcel: mirrored),
        ArchitectSiteParcel.elementId,
      );
    }

    return (storey, null);
  }

  // --- SUBSECTION: [TAG:ELEMENT_MIRROR_BATCH] Reflection with group and dimension associations ---
  (ArchitectStorey, List<String>) mirrorElementsByIds(
    ArchitectStorey storey,
    Set<String> elementIds, {
    required Offset origin,
    required Offset direction,
    bool isDuplicate = false,
    bool copyGroups = true,
    Map<String, String>? idMap,
    Map<String, String>? copiedIds,
  }) {
    var currentStorey = storey;
    final affectedIds = <String>[];
    final copied = <String, String>{};
    for (final id in elementIds) {
      final (updated, affectedId) = mirrorElementById(
        currentStorey,
        id,
        origin: origin,
        direction: direction,
        isDuplicate: isDuplicate,
        newId: idMap?[id],
      );
      if (affectedId != null) {
        currentStorey = updated;
        affectedIds.add(affectedId);
        copied[id] = affectedId;
        copiedIds?[id] = affectedId;
      }
    }
    currentStorey = ArchitectMirrorGeometry.dimensionReferences(
      storey,
      currentStorey,
      mirroredIds: copied,
      duplicate: isDuplicate,
      origin: origin,
      direction: direction,
    );
    if (isDuplicate && copyGroups) {
      var groupIndex = 0;
      currentStorey = currentStorey.copyWith(
        groups: [
          ...currentStorey.groups,
          ...ArchitectElementGroup.copies(
            storey.groups,
            copied,
            () => idMap != null && affectedIds.isNotEmpty
                ? '${affectedIds.first}_group_${groupIndex++}'
                : ArchitectElementId.next('group'),
          ),
        ],
      );
    }
    return (currentStorey, affectedIds);
  }

  // === SECTION: [SEC-03-HELPERS] [TAG:ELEMENT_HELPERS] Deletion, connected chains and distance ===
  ArchitectStorey deleteElementsByIds(
    ArchitectStorey storey,
    Set<String> elementIds,
  ) {
    if (elementIds.isEmpty) return storey;
    return storey.copyWith(
      walls: storey.walls
          .where((w) => !elementIds.contains(w.id))
          .map(
            (w) => w.copyWith(
              doors: w.doors.where((d) => !elementIds.contains(d.id)).toList(),
              windows: w.windows.where((win) => !elementIds.contains(win.id)).toList(),
            ),
          )
          .toList(),
      columns: storey.columns.where((c) => !elementIds.contains(c.id)).toList(),
      beams: storey.beams.where((b) => !elementIds.contains(b.id)).toList(),
      slabs: storey.slabs.where((s) => !elementIds.contains(s.id)).toList(),
      ceilings: storey.ceilings.where((c) => !elementIds.contains(c.id)).toList(),
      roofs: storey.roofs
          .where((r) => !elementIds.contains(r.id))
          .map(
            (r) => r.slopeArrows.any((a) => elementIds.contains(a.id))
                ? r.copyWith(
                    slopeArrows: r.slopeArrows
                        .where((a) => !elementIds.contains(a.id))
                        .toList(),
                  )
                : r,
          )
          .toList(),
      openings: storey.openings.where((o) => !elementIds.contains(o.id)).toList(),
      stairs: storey.stairs.where((s) => !elementIds.contains(s.id)).toList(),
      dimensions: storey.dimensions.where((d) => !elementIds.contains(d.id)).toList(),
      elevationMarkers: storey.elevationMarkers
          .where((e) => !elementIds.contains(e.id))
          .toList(),
      annotations: storey.annotations.where((a) => !elementIds.contains(a.id)).toList(),
      floorDrains: storey.floorDrains.where((d) => !elementIds.contains(d.id)).toList(),
      decorativeElements: storey.decorativeElements
          .where((d) => !elementIds.contains(d.id))
          .toList(),
      cadPrimitives: storey.cadPrimitives
          .where((c) => !elementIds.contains(c.id))
          .toList(),
      components: storey.components.where((c) => !elementIds.contains(c.id)).toList(),
      zones: storey.zones.where((z) => !elementIds.contains(z.id)).toList(),
      pathways: storey.pathways
          .where((p) => !elementIds.contains(p.id))
          .map(
            (p) => p.slopeArrows.any((a) => elementIds.contains(a.id))
                ? p.copyWith(
                    slopeArrows: p.slopeArrows
                        .where((a) => !elementIds.contains(a.id))
                        .toList(),
                  )
                : p,
          )
          .toList(),
      streets: storey.streets.where((s) => !elementIds.contains(s.id)).toList(),
      vegetation: storey.vegetation.where((v) => !elementIds.contains(v.id)).toList(),
      siteFences: storey.siteFences.where((f) => !elementIds.contains(f.id)).toList(),
      clearSiteParcel:
          storey.isSite && elementIds.contains(ArchitectSiteParcel.elementId),
    );
  }

  Set<String> findConnectedWallChain(
    ArchitectStorey storey,
    String startWallId,
  ) {
    final startWall = storey.walls
        .where((w) => w.id == startWallId)
        .firstOrNull;
    if (startWall == null) return {startWallId};

    final result = <String>{startWallId};
    final queue = <ArchitectWall>[startWall];

    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      final currEndpoints = [current.startPoint, current.endPoint];

      for (final other in storey.walls) {
        if (result.contains(other.id)) continue;

        final tolerance =
            math.max(current.thickness, other.thickness) * 1.2 + 0.05;
        final otherEndpoints = [other.startPoint, other.endPoint];

        bool connected = false;
        // Corner connection (endpoint to endpoint)
        for (final p1 in currEndpoints) {
          for (final p2 in otherEndpoints) {
            if ((p1 - p2).distance <= tolerance) {
              connected = true;
              break;
            }
          }
          if (connected) break;
        }

        // T-junction (endpoint of one to body of the other)
        if (!connected) {
          for (final p in currEndpoints) {
            if (_pointToSegmentDistance(p, other.startPoint, other.endPoint) <=
                other.thickness / 2.0 + 0.08) {
              connected = true;
              break;
            }
          }
        }
        if (!connected) {
          for (final p in otherEndpoints) {
            if (_pointToSegmentDistance(
                  p,
                  current.startPoint,
                  current.endPoint,
                ) <=
                current.thickness / 2.0 + 0.08) {
              connected = true;
              break;
            }
          }
        }

        if (connected) {
          result.add(other.id);
          queue.add(other);
        }
      }
    }
    return result;
  }

  // ===========================================================================
  // 14. HELPER GEOMETRY
  // ===========================================================================

  static double _pointToSegmentDistance(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq < 1e-8) return (p - a).distance;

    final ap = p - a;
    final t = ((ap.dx * ab.dx + ap.dy * ab.dy) / lenSq).clamp(0.0, 1.0);
    final proj = a + ab * t;
    return (p - proj).distance;
  }
}
