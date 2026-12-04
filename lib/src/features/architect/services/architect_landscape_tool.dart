import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import '../../bim_editing/geometry/bim_line_geometry.dart';
import '../models/architect_project.dart';
import 'architect_chamfer_fillet.dart';

/// Corner treatment automatically applied at bends while chaining pathways.
enum PathwayDraftCornerMode { none, chamfer, fillet }

// ============================================================================
// MASTER ARCHITECT LANDSCAPE TOOL LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_landscape_tool.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-MODELS]  [TAG:ARCH_TOOL_ARCHITEC] Declarations: `ArchitectPadGuide`, `ArchitectPickedContourCandidate`
// [SEC-02-STATE]   [TAG:ARCH_TOOL_STATE] `ArchitectLandscapeTool` state fields (45 fields: `terrainState`, `t
// [SEC-03-COMMITS] [TAG:ARCH_TOOL_COMMIT_HANDLERS] Placement & Geometry Commit Handlers: `applySpeciesDefaults`, `apply
// [SEC-04-TOUCH]   [TAG:ARCH_TOOL_TOUCH_INPUT] Pointer & Gesture Dispatch: `handleTap` (1 methods)
// [SEC-05-COMMITS] [TAG:ARCH_TOOL_COMMIT_DRAFT] Placement & Geometry Commit Handlers: `commitDraft` (1 methods)
// [SEC-06-HITS]    [TAG:ARCH_TOOL_HIT_TESTING] Hit Testing & Candidate Picking: `hitTestLandscapeElement`, `syncTer
// [SEC-07-CORE]    [TAG:ARCH_TOOL_CORE_LOGIC] Core Operations & Helpers: `translateSelected`, `terrainStateOf`, `e
// [SEC-08-CORE]    [TAG:ARCH_TOOL_DELETE_SELECTED] Core Operations & Helpers: `deleteSelected`, `_deleteFromSurface`, `
// [SEC-09-ANALYSIS] [TAG:ARCH_TOOL_STRUCT_ANALYSIS] Engineering Analysis & Verification: `resolvePadDraftGuides`, `resol
// ============================================================================


// === SECTION: [SEC-01-MODELS] CLASSES & HELPERS (ArchitectPadGuide) ===
// --- SUBSECTION: [TAG:ARCH_TOOL_ARCHITEC] Declarations: `ArchitectPadGuide`, `ArchitectPickedContourCandidate` ---
typedef ArchitectPadGuide = ({
  Offset point,
  List<(Offset, Offset)> guides,
  int? degrees,
});

/// Candidate contour curve detected under the lifted pointer on a CAD underlay.
class ArchitectPickedContourCandidate {
  final List<Offset> points;
  final bool closed;
  final double? suggestedElevation;
  final String? sourceLayer;
  final Offset? anchorPoint;

  const ArchitectPickedContourCandidate({
    required this.points,
    this.closed = false,
    this.suggestedElevation,
    this.sourceLayer,
    this.anchorPoint,
  });
}

// === SECTION: [SEC-02-STATE] ARCHITECTLANDSCAPETOOL STATE & FIELDS ===
// --- SUBSECTION: [TAG:ARCH_TOOL_STATE] `ArchitectLandscapeTool` state fields (45 fields: `terrainState`, `terrainMode`, `terrainElevation`, `terrainDatumElevation`, `contourInterval`) ---
/// Unified controller and geometry helper for the Landscape tool category:
/// Terrain (`terrain`), Pathway with Automatic Curb (`pathway`),
/// Vegetation (`vegetation`), and Site Fence / Gabion / Retaining Wall (`siteFence`).
class ArchitectLandscapeTool extends ChangeNotifier {
  // --- Terrain State ---
  ArchitectTerrainState terrainState = ArchitectTerrainState.existing;
  ArchitectTerrainDraftMode terrainMode = ArchitectTerrainDraftMode.boundary;
  double terrainElevation = 0.0;
  double terrainDatumElevation = 0.0;
  double contourInterval = 0.0;
  double contourAbsoluteElevation = 0.0;
  bool contourClosed = false;
  bool contourMajor = false;
  bool contourAutoTrace = true;
  ArchitectPickedContourCandidate? pickedContourPreview;

// === SECTION: [SEC-03-COMMITS] PLACEMENT & GEOMETRY COMMIT HANDLERS ===
// --- SUBSECTION: [TAG:ARCH_TOOL_COMMIT_HANDLERS] Placement & Geometry Commit Handlers: `applySpeciesDefaults`, `applyFencePresetDefaults`, `canCommit`, `canCloseDraftToStart` (11 methods) ---
  /// True when the active tool/mode picks an existing/underlay contour with the lifted pointer.
  bool isPickingContour(String toolName) =>
      (toolName == 'terrain' &&
          terrainMode == ArchitectTerrainDraftMode.pickContour) ||
      (toolName == 'contour' && contourAutoTrace && draftPoints.isEmpty);

  /// True when tapping near the first draft point closes/commits the drafted loop.
  bool canCloseDraftToStart(String toolName) => switch (toolName) {
    'terrainPad' => true,
    'terrain' =>
      terrainMode == ArchitectTerrainDraftMode.boundary ||
          terrainMode == ArchitectTerrainDraftMode.pad ||
          terrainMode == ArchitectTerrainDraftMode.hole ||
          terrainMode == ArchitectTerrainDraftMode.contour,
    'contour' => true,
    'pathway' => pathwayClosed,
    'street' => streetClosed,
    _ => false,
  };

  /// True when drafting an orthogonal/polygonal closed boundary (not a spline contour).
  bool isClosedPolygonDraft(String toolName) => switch (toolName) {
    'terrainPad' => true,
    'terrain' =>
      terrainMode == ArchitectTerrainDraftMode.boundary ||
          terrainMode == ArchitectTerrainDraftMode.pad ||
          terrainMode == ArchitectTerrainDraftMode.hole,
    'pathway' => pathwayClosed,
    'street' => streetClosed,
    _ => false,
  };

  // --- Pathway State ---
  double pathwayWidth = 1.50;
  ArchitectPathwayCurbMode pathwayCurbMode = ArchitectPathwayCurbMode.both;
  double pathwayCurbWidth = 0.15;
  double pathwayCurbHeight = 0.12;
  ArchitectPavingMaterial pathwayMaterial = ArchitectPavingMaterial.stoneSlabs;
  bool pathwayClosed = false;
  PathwayReferenceLine pathwayReferenceLine = PathwayReferenceLine.center;
  bool pathwayChained = true;
  bool pathwayArcMode = false;
  double pathwayDraftArcBulge = 0.0;
  PathwayDraftCornerMode pathwayCornerMode = PathwayDraftCornerMode.none;
  double pathwayDraftChamferDistance = 0.50;
  double pathwayDraftFilletRadius = 1.00;
  bool pathwayAutoStairs = true;
  String? lastDraftedPathwayId;

  // --- Vegetation State ---
  ArchitectPlantSpecies plantSpecies = ArchitectPlantSpecies.deciduousCanopy;
  ArchitectVegetationPlacementMode plantPlacementMode =
      ArchitectVegetationPlacementMode.single;
  double plantCrownDiameter = 4.0;
  double plantHeight = 5.5;
  double plantRowSpacing = 4.0;
  double hedgeWidth = 0.60;

  // --- Site Fence State ---
  ArchitectSiteFencePreset fencePreset = ArchitectSiteFencePreset.piersAndSlats;
  double fenceHeight = 1.80;
  double fenceThickness = 0.25;
  double fencePierSpacing = 2.50;
  ArchitectFenceSlopeMode fenceSlopeMode = ArchitectFenceSlopeMode.stepped;

  // --- Street State ---
  double streetRoadWidth = 6.00;
  double streetCurbWidth = 0.15;
  double streetCurbHeight = 0.12;
  bool streetHasLeftSidewalk = true;
  double streetLeftSidewalkWidth = 1.50;
  bool streetHasRightSidewalk = true;
  double streetRightSidewalkWidth = 1.50;
  ArchitectRoadMarkingStyle streetMarkingStyle =
      ArchitectRoadMarkingStyle.dashed;
  double streetMarkingWidth = 0.12;
  ArchitectPavingMaterial streetRoadMaterial = ArchitectPavingMaterial.asphalt;
  ArchitectPavingMaterial streetSidewalkMaterial =
      ArchitectPavingMaterial.cobblePavers;
  bool streetClosed = false;

  // --- Active Polyline/Polygon Draft Chain ---
  final List<Offset> draftPoints = <Offset>[];
  int _revision = 0;

  /// Increments on every controller notification so UI state tuples and listeners
  /// detect any landscape tool property or draft mutation cleanly.
  int get revision => _revision;

  bool get isDrafting => draftPoints.isNotEmpty;

  @override
  void notifyListeners() {
    _revision++;
    super.notifyListeners();
  }

  /// Notifies attached listeners after external property mutations.
  void notifyChanged() => notifyListeners();

  void clearDraft() {
    draftPoints.clear();
    pickedContourPreview = null;
    lastDraftedPathwayId = null;
    pathwayDraftArcBulge = 0.0;
    notifyListeners();
  }

  void flipPathwayDraftSide() {
    if (pathwayReferenceLine == PathwayReferenceLine.left) {
      pathwayReferenceLine = PathwayReferenceLine.right;
    } else if (pathwayReferenceLine == PathwayReferenceLine.right) {
      pathwayReferenceLine = PathwayReferenceLine.left;
    }
    if (pathwayCurbMode == ArchitectPathwayCurbMode.left) {
      pathwayCurbMode = ArchitectPathwayCurbMode.right;
    } else if (pathwayCurbMode == ArchitectPathwayCurbMode.right) {
      pathwayCurbMode = ArchitectPathwayCurbMode.left;
    }
    notifyListeners();
  }

  void setPickedContourPreview(ArchitectPickedContourCandidate? candidate) {
    pickedContourPreview = candidate;
    notifyListeners();
  }

  void undoLastPoint() {
    if (draftPoints.isNotEmpty) {
      draftPoints.removeLast();
      notifyListeners();
    }
  }

  void applySpeciesDefaults(ArchitectPlantSpecies species) {
    plantSpecies = species;
    switch (species) {
      case ArchitectPlantSpecies.deciduousCanopy:
        plantCrownDiameter = 4.2;
        plantHeight = 5.8;
        if (plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          plantPlacementMode = ArchitectVegetationPlacementMode.single;
        }
      case ArchitectPlantSpecies.deciduousMinimal:
        plantCrownDiameter = 3.6;
        plantHeight = 5.0;
        if (plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          plantPlacementMode = ArchitectVegetationPlacementMode.single;
        }
      case ArchitectPlantSpecies.coniferPine:
        plantCrownDiameter = 3.2;
        plantHeight = 6.5;
        if (plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          plantPlacementMode = ArchitectVegetationPlacementMode.single;
        }
      case ArchitectPlantSpecies.columnarCypress:
        plantCrownDiameter = 1.2;
        plantHeight = 4.5;
        plantRowSpacing = 1.8;
        if (plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          plantPlacementMode = ArchitectVegetationPlacementMode.single;
        }
      case ArchitectPlantSpecies.ornamentalPalm:
        plantCrownDiameter = 3.5;
        plantHeight = 5.2;
        if (plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          plantPlacementMode = ArchitectVegetationPlacementMode.single;
        }
      case ArchitectPlantSpecies.shrubCluster:
        plantCrownDiameter = 1.4;
        plantHeight = 1.1;
        plantRowSpacing = 1.5;
        if (plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          plantPlacementMode = ArchitectVegetationPlacementMode.single;
        }
      case ArchitectPlantSpecies.trimmedHedge:
        plantPlacementMode = ArchitectVegetationPlacementMode.hedge;
        hedgeWidth = 0.60;
        plantHeight = 1.30;
      case ArchitectPlantSpecies.artisticLowPoly:
        plantCrownDiameter = 3.8;
        plantHeight = 5.6;
        if (plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          plantPlacementMode = ArchitectVegetationPlacementMode.single;
        }
    }
    notifyListeners();
  }

  void applyFencePresetDefaults(ArchitectSiteFencePreset preset) {
    fencePreset = preset;
    switch (preset) {
      case ArchitectSiteFencePreset.piersAndSlats:
        fenceHeight = 1.80;
        fenceThickness = 0.25;
        fencePierSpacing = 2.50;
      case ArchitectSiteFencePreset.gabionFence:
        fenceHeight = 1.80;
        fenceThickness = 0.40;
        fencePierSpacing = 2.50;
      case ArchitectSiteFencePreset.gabionRetaining:
        fenceHeight = 1.50;
        fenceThickness = 0.80;
        fencePierSpacing = 3.00;
      case ArchitectSiteFencePreset.modernLouvers:
        fenceHeight = 1.80;
        fenceThickness = 0.18;
        fencePierSpacing = 2.20;
      case ArchitectSiteFencePreset.classicIron:
        fenceHeight = 1.75;
        fenceThickness = 0.24;
        fencePierSpacing = 2.60;
      case ArchitectSiteFencePreset.rcRetaining:
        fenceHeight = 1.60;
        fenceThickness = 0.30;
        fencePierSpacing = 3.00;
    }
    notifyListeners();
  }

  bool canCommit(String toolName) {
    return switch (toolName) {
      'terrainPad' => draftPoints.length >= 3,
      'terrain' => switch (terrainMode) {
        ArchitectTerrainDraftMode.boundary ||
        ArchitectTerrainDraftMode.hole ||
        ArchitectTerrainDraftMode.pad =>
          draftPoints.length >= 3,
        ArchitectTerrainDraftMode.boundaryRect => draftPoints.length >= 2,
        ArchitectTerrainDraftMode.contour => draftPoints.length >= 2,
        ArchitectTerrainDraftMode.pickContour ||
        ArchitectTerrainDraftMode.spot => false,
      },
      'contour' => draftPoints.length >= 2,
      'pathway' => draftPoints.length >= (pathwayClosed ? 3 : 2),
      'street' => draftPoints.length >= (streetClosed ? 3 : 2),
      'vegetation' =>
        plantPlacementMode != ArchitectVegetationPlacementMode.single &&
            draftPoints.length >= 2,
      'siteFence' => draftPoints.length >= 2,
      _ => false,
    };
  }

// === SECTION: [SEC-04-TOUCH] POINTER & GESTURE DISPATCH ===
// --- SUBSECTION: [TAG:ARCH_TOOL_TOUCH_INPUT] Pointer & Gesture Dispatch: `handleTap` (1 methods) ---
  /// Handles a canvas tap in world coordinates.
  /// Returns an updated [ArchitectProject] when a single-tap element is placed
  /// (or when a closed boundary/pad is closed by tapping the start vertex),
  /// or `null` when the tap simply appends to [draftPoints].
  ArchitectProject? handleTap({
    required String toolName,
    required Offset worldPoint,
    required ArchitectProject project,
    double closeThresholdWorld = 0.35,
  }) {
    final nowMicros = DateTime.now().microsecondsSinceEpoch;
    final draftMode = toolName == 'terrainPad'
        ? ArchitectTerrainDraftMode.pad
        : terrainMode;
    switch (toolName) {
      case 'terrainPad':
      case 'terrain':
        if (draftMode == ArchitectTerrainDraftMode.spot) {
          final spot = ArchitectTerrainSpot(
            id: 'terr_spot_$nowMicros',
            position: worldPoint,
            elevation: terrainElevation,
            manual: true,
          );
          final surface = _targetSurface(project);
          final nextSurface = surface.copyWith(
            spots: [...surface.spots, spot],
          );
          return _updateSurface(project, nextSurface);
        }
        if (draftMode == ArchitectTerrainDraftMode.boundaryRect) {
          if (draftPoints.isEmpty) {
            draftPoints.add(worldPoint);
            return null;
          }
          final a = draftPoints.first;
          final b = worldPoint;
          if ((a.dx - b.dx).abs() < 0.1 || (a.dy - b.dy).abs() < 0.1) {
            return null;
          }
          draftPoints.add(b);
          return commitDraft(toolName: toolName, project: project);
        }
        if ((draftMode == ArchitectTerrainDraftMode.boundary ||
                draftMode == ArchitectTerrainDraftMode.pad ||
                draftMode == ArchitectTerrainDraftMode.hole) &&
            draftPoints.length >= 3 &&
            (worldPoint - draftPoints.first).distance <= closeThresholdWorld) {
          return commitDraft(toolName: toolName, project: project);
        }
        if (draftMode == ArchitectTerrainDraftMode.contour &&
            draftPoints.length >= 3 &&
            (worldPoint - draftPoints.first).distance <= closeThresholdWorld) {
          contourClosed = true;
          return commitDraft(toolName: toolName, project: project);
        }
        if (draftMode == ArchitectTerrainDraftMode.pickContour) {
          return null;
        }
        draftPoints.add(worldPoint);
        return null;

      case 'contour':
        if (draftPoints.length >= 3 &&
            (worldPoint - draftPoints.first).distance <= closeThresholdWorld) {
          contourClosed = true;
          return commitDraft(toolName: toolName, project: project);
        }
        draftPoints.add(worldPoint);
        return null;

      case 'pathway':
        if (!pathwayClosed) {
          if (draftPoints.isEmpty) {
            draftPoints.add(worldPoint);
            lastDraftedPathwayId = null;
            return null;
          }
          return commitPathwayDraftSegment(
            project: project,
            endPoint: worldPoint,
            arcBulge: pathwayArcMode ? pathwayDraftArcBulge : 0.0,
          );
        }
        if (pathwayClosed &&
            draftPoints.length >= 3 &&
            (worldPoint - draftPoints.first).distance <= closeThresholdWorld) {
          return commitDraft(toolName: toolName, project: project);
        }
        draftPoints.add(worldPoint);
        return null;

      case 'vegetation':
        if (plantPlacementMode == ArchitectVegetationPlacementMode.single &&
            plantSpecies != ArchitectPlantSpecies.trimmedHedge) {
          final item = ArchitectVegetationItem(
            id: 'vege_$nowMicros',
            species: plantSpecies,
            position: worldPoint,
            crownDiameter: plantCrownDiameter,
            height: plantHeight,
          );
          final storey = project.landscapeTargetStorey;
          return project.updateStorey(
            storey.copyWith(vegetation: [...storey.vegetation, item]),
            recalculateAbove: false,
          );
        }
        draftPoints.add(worldPoint);
        return null;

      case 'siteFence':
        draftPoints.add(worldPoint);
        return null;

      case 'street':
        if (streetClosed &&
            draftPoints.length >= 3 &&
            (worldPoint - draftPoints.first).distance <= closeThresholdWorld) {
          return commitDraft(toolName: toolName, project: project);
        }
        draftPoints.add(worldPoint);
        return null;

      default:
        return null;
    }
  }

// === SECTION: [SEC-05-COMMITS] PLACEMENT & GEOMETRY COMMIT HANDLERS ===
// --- SUBSECTION: [TAG:ARCH_TOOL_COMMIT_DRAFT] Placement & Geometry Commit Handlers: `commitDraft` (1 methods) ---
  /// Commits the current multi-point [draftPoints] chain and clears the draft.
  ArchitectProject? commitDraft({
    required String toolName,
    required ArchitectProject project,
  }) {
    if (!canCommit(toolName)) return null;
    final pts = List<Offset>.unmodifiable(draftPoints);
    final nowMicros = DateTime.now().microsecondsSinceEpoch;
    draftPoints.clear();
    final draftMode = toolName == 'terrainPad'
        ? ArchitectTerrainDraftMode.pad
        : terrainMode;

    switch (toolName) {
      case 'terrainPad':
      case 'terrain':
        final surface = _targetSurface(project);
        if (draftMode == ArchitectTerrainDraftMode.boundaryRect &&
            pts.length >= 2) {
          final a = pts.first;
          final b = pts.last;
          final minX = math.min(a.dx, b.dx);
          final maxX = math.max(a.dx, b.dx);
          final minY = math.min(a.dy, b.dy);
          final maxY = math.max(a.dy, b.dy);
          final rectPoly = [
            Offset(minX, minY),
            Offset(maxX, minY),
            Offset(maxX, maxY),
            Offset(minX, maxY),
          ];
          final boundary = ArchitectTerrainBoundary(
            id: 'terr_bnd_$nowMicros',
            polygon: rectPoly,
            elevation: 0.0,
            autoInterpolateElevation: true,
          );
          return _updateSurface(
            project,
            surface.copyWith(
              datumElevation: _resolvedDatum(project),
              boundaries: [...surface.boundaries, boundary],
            ).adoptingUnlinkedMembersFor(boundary),
          );
        }
        if (draftMode == ArchitectTerrainDraftMode.boundary ||
            draftMode == ArchitectTerrainDraftMode.hole ||
            draftMode == ArchitectTerrainDraftMode.pad) {
          final isOuter = draftMode == ArchitectTerrainDraftMode.boundary;
          final isHole = draftMode == ArchitectTerrainDraftMode.hole;
          final bndId = 'terr_bnd_$nowMicros';
          final hostId = isOuter
              ? null
              : surface.resolveHostBoundaryIdForPoints(pts);
          final nextSpots = isHole
              ? surface.withHoleVertexSpots(
                  holeId: bndId,
                  points: pts,
                  fallbackRelativeElevation: terrainElevation,
                )
              : surface.spots;
          final boundary = ArchitectTerrainBoundary(
            id: bndId,
            polygon: pts,
            elevation: isOuter ? 0.0 : terrainElevation,
            isCutoutPad: draftMode == ArchitectTerrainDraftMode.pad,
            isHole: isHole,
            autoInterpolateElevation: isOuter,
            hostBoundaryId: hostId,
          );
          var nextSurface = surface.copyWith(
            datumElevation: _resolvedDatum(project),
            boundaries: [...surface.boundaries, boundary],
            spots: nextSpots,
          );
          if (isOuter) {
            nextSurface = nextSurface.adoptingUnlinkedMembersFor(boundary);
          }
          return _updateSurface(project, nextSurface);
        } else if (draftMode == ArchitectTerrainDraftMode.contour) {
          final datum = _resolvedDatum(project);
          final effectiveElevation = contourAbsoluteElevation != 0.0
              ? (contourAbsoluteElevation - datum)
              : terrainElevation;
          final contour = ArchitectTerrainContour(
            id: 'terr_cnt_$nowMicros',
            points: pts,
            elevation: effectiveElevation,
            rawAbsoluteElevation: contourAbsoluteElevation != 0.0
                ? contourAbsoluteElevation
                : (effectiveElevation + datum),
            closed: contourClosed,
            isMajor: contourMajor,
            isSpline: true,
            hostBoundaryId: surface.resolveHostBoundaryIdForPoints(pts),
          );
          return _updateSurface(
            project,
            surface.copyWith(
              datumElevation: datum,
              contours: [...surface.contours, contour],
            ),
          );
        }
        return null;

      case 'contour':
        final surface = _targetSurface(project);
        final datum = _resolvedDatum(project);
        final effectiveElevation = contourAbsoluteElevation != 0.0
            ? (contourAbsoluteElevation - datum)
            : terrainElevation;
        final contour = ArchitectTerrainContour(
          id: 'terr_cnt_$nowMicros',
          points: pts,
          elevation: effectiveElevation,
          rawAbsoluteElevation: contourAbsoluteElevation != 0.0
              ? contourAbsoluteElevation
              : (effectiveElevation + datum),
          closed: contourClosed,
          isMajor: contourMajor,
          isSpline: true,
          hostBoundaryId: surface.resolveHostBoundaryIdForPoints(pts),
        );
        return _updateSurface(
          project,
          surface.copyWith(
            datumElevation: datum,
            contours: [...surface.contours, contour],
          ),
        );

      case 'pathway':
        final storey = project.landscapeTargetStorey;
        if (pathwayClosed) {
          final pathway = ArchitectPathway(
            id: 'path_$nowMicros',
            points: pts,
            width: pathwayWidth,
            curbMode: pathwayCurbMode,
            curbWidth: pathwayCurbWidth,
            curbHeight: pathwayCurbHeight,
            material: pathwayMaterial,
            closed: true,
          );
          return project.updateStorey(
            storey.copyWith(pathways: [...storey.pathways, pathway]),
            recalculateAbove: false,
          );
        }
        final segs = <ArchitectPathway>[
          for (var i = 0; i < pts.length - 1; i++)
            buildPathwaySegment(
              id: i == 0 ? 'path_$nowMicros' : 'path_${nowMicros}_$i',
              start: pts[i],
              end: pts[i + 1],
            ),
        ];
        return project.updateStorey(
          storey.copyWith(pathways: [...storey.pathways, ...segs]),
          recalculateAbove: false,
        );

      case 'vegetation':
        final storey = project.landscapeTargetStorey;
        if (plantSpecies == ArchitectPlantSpecies.trimmedHedge ||
            plantPlacementMode == ArchitectVegetationPlacementMode.hedge) {
          final hedge = ArchitectVegetationItem(
            id: 'hedge_$nowMicros',
            species: ArchitectPlantSpecies.trimmedHedge,
            position: pts.first,
            crownDiameter: hedgeWidth,
            height: plantHeight,
            points: pts,
            hedgeWidth: hedgeWidth,
          );
          return project.updateStorey(
            storey.copyWith(vegetation: [...storey.vegetation, hedge]),
            recalculateAbove: false,
          );
        }
        // Row placement along chain
        final rowItems = <ArchitectVegetationItem>[];
        final step = plantRowSpacing.clamp(0.5, 50.0);
        int idx = 0;
        for (int i = 0; i < pts.length - 1; i++) {
          final a = pts[i];
          final b = pts[i + 1];
          final segLen = (b - a).distance;
          if (segLen < 1e-4) continue;
          final u = (b - a) / segLen;
          final startD = i == 0 ? 0.0 : step;
          for (double d = startD; d <= segLen + 1e-4; d += step) {
            final pos = a + u * math.min(d, segLen);
            rowItems.add(
              ArchitectVegetationItem(
                id: 'vege_${nowMicros}_${idx++}',
                species: plantSpecies,
                position: pos,
                crownDiameter: plantCrownDiameter,
                height: plantHeight,
              ),
            );
          }
        }
        if (rowItems.isEmpty) return null;
        return project.updateStorey(
          storey.copyWith(vegetation: [...storey.vegetation, ...rowItems]),
          recalculateAbove: false,
        );

      case 'siteFence':
        final fence = ArchitectSiteFence(
          id: 'fence_$nowMicros',
          points: pts,
          preset: fencePreset,
          height: fenceHeight,
          thickness: fenceThickness,
          pierSpacing: fencePierSpacing,
          slopeMode: fenceSlopeMode,
        );
        final storey = project.landscapeTargetStorey;
        return project.updateStorey(
          storey.copyWith(siteFences: [...storey.siteFences, fence]),
          recalculateAbove: false,
        );

      case 'street':
        final street = ArchitectStreet(
          id: 'street_$nowMicros',
          points: pts,
          closed: streetClosed,
          roadWidth: streetRoadWidth,
          curbWidth: streetCurbWidth,
          curbHeight: streetCurbHeight,
          hasLeftSidewalk: streetHasLeftSidewalk,
          leftSidewalkWidth: streetLeftSidewalkWidth,
          hasRightSidewalk: streetHasRightSidewalk,
          rightSidewalkWidth: streetRightSidewalkWidth,
          markingStyle: streetMarkingStyle,
          markingWidth: streetMarkingWidth,
          roadMaterial: streetRoadMaterial,
          sidewalkMaterial: streetSidewalkMaterial,
        );
        final storey = project.landscapeTargetStorey;
        return project.updateStorey(
          storey.copyWith(streets: [...storey.streets, street]),
          recalculateAbove: false,
        );

      default:
        return null;
    }
  }

// === SECTION: [SEC-06-HITS] HIT TESTING & CANDIDATE PICKING ===
// --- SUBSECTION: [TAG:ARCH_TOOL_HIT_TESTING] Hit Testing & Candidate Picking: `hitTestLandscapeElement`, `syncTerrainFromGeodesy`, `updateSurfaceContourInterval`, `_updateSurface` (9 methods) ---
  /// Synchronizes `existingTerrain` (and `proposedTerrain` if empty) from `project.geodeticSurvey`.
  ArchitectProject syncTerrainFromGeodesy(ArchitectProject project) {
    final survey = project.geodeticSurvey;
    if (survey == null ||
        (survey.contours.isEmpty && survey.spotElevations.isEmpty)) {
      return project;
    }
    final userDatum = project.existingTerrain.datumElevation.abs() > 1e-4
        ? project.existingTerrain.datumElevation
        : (project.proposedTerrain.datumElevation.abs() > 1e-4
            ? project.proposedTerrain.datumElevation
            : terrainDatumElevation);
    var syncedExisting = ArchitectTerrainSurface.fromGeodeticSurvey(
      survey,
      state: ArchitectTerrainState.existing,
    );
    if (userDatum.abs() > 1e-4) {
      syncedExisting = syncedExisting.withDatumElevation(userDatum);
    }
    var nextProposed = project.proposedTerrain.isEmpty
        ? ArchitectTerrainSurface.fromGeodeticSurvey(
            survey,
            state: ArchitectTerrainState.proposed,
          )
        : project.proposedTerrain;
    if (userDatum.abs() > 1e-4 && project.proposedTerrain.isEmpty) {
      nextProposed = nextProposed.withDatumElevation(userDatum);
    }
    return project.copyWith(
      existingTerrain: syncedExisting,
      proposedTerrain: nextProposed,
      updatedAt: DateTime.now(),
    );
  }

  double _resolvedDatum(ArchitectProject project) {
    final target = _targetSurface(project);
    if (target.datumElevation.abs() > 1e-4) return target.datumElevation;
    final other = terrainState == ArchitectTerrainState.existing
        ? project.proposedTerrain
        : project.existingTerrain;
    if (other.datumElevation.abs() > 1e-4) return other.datumElevation;
    return terrainDatumElevation;
  }

  ArchitectTerrainSurface _targetSurface(ArchitectProject project) =>
      terrainState == ArchitectTerrainState.existing
      ? project.existingTerrain
      : project.proposedTerrain;

  ArchitectProject _updateSurface(
    ArchitectProject project,
    ArchitectTerrainSurface surface,
  ) {
    return terrainState == ArchitectTerrainState.existing
        ? project.copyWith(
            existingTerrain: surface,
            updatedAt: DateTime.now(),
          )
        : project.copyWith(
            proposedTerrain: surface,
            updatedAt: DateTime.now(),
          );
  }

  /// Clones `existingTerrain` into `proposedTerrain` (1-click Proposed from Existing).
  static ArchitectProject cloneExistingToProposed(ArchitectProject project) {
    if (project.existingTerrain.isEmpty) return project;
    return project.copyWith(
      proposedTerrain: project.existingTerrain.cloneAsProposed(),
      updatedAt: DateTime.now(),
    );
  }

  /// Updates the building ±0.00 datum elevation on both Existing and Proposed
  /// terrain surfaces while preserving all contours' and spots' absolute geodetic elevations.
  static ArchitectProject updateSurfaceDatum(
    ArchitectProject project, {
    required ArchitectTerrainState state,
    required double newDatum,
  }) {
    final nextExisting = project.existingTerrain.withDatumElevation(newDatum);
    final nextProposed = project.proposedTerrain.withDatumElevation(newDatum);
    return project.copyWith(
      existingTerrain: nextExisting,
      proposedTerrain: nextProposed,
      updatedAt: DateTime.now(),
    );
  }

  static ArchitectProject updateSurfaceContourInterval(
    ArchitectProject project, {
    required double intervalMeters,
    required bool manual,
  }) {
    final clean = intervalMeters <= 1e-4 ? 0.0 : double.parse(intervalMeters.toStringAsFixed(4));
    final isManual = clean > 1e-4 && manual;
    return project.copyWith(
      existingTerrain: project.existingTerrain.copyWith(
        contourInterval: clean,
        contourIntervalManual: isManual,
      ),
      proposedTerrain: project.proposedTerrain.copyWith(
        contourInterval: clean,
        contourIntervalManual: isManual,
      ),
      updatedAt: DateTime.now(),
    );
  }

  // ===========================================================================
  // HIT-TESTING, SELECTION MOVE & DELETION HELPERS
  // ===========================================================================

  static String? hitTestLandscapeElement({
    required ArchitectProject project,
    required ArchitectStorey storey,
    required Offset worldPoint,
    required double hitTolerance,
  }) {
    // 1. Vegetation items on active storey
    if (project.isLayerVisible(ArchitectLayer.vegetationLayerId)) {
      for (final item in storey.vegetation.reversed) {
        if (!project.isElementVisible(
          item.id,
          ArchitectLayer.vegetationLayerId,
        )) {
          continue;
        }
        if (item.containsPoint(worldPoint, tolerance: hitTolerance)) {
          return item.id;
        }
      }
    }

    // 2. Streets on active storey
    if (project.isLayerVisible(ArchitectLayer.streetLayerId)) {
      for (final street in storey.streets.reversed) {
        if (!project.isElementVisible(
          street.id,
          ArchitectLayer.streetLayerId,
        )) {
          continue;
        }
        if (street.containsPoint(worldPoint, tolerance: hitTolerance)) {
          return street.id;
        }
      }
    }

    // 2. Site fences on active storey
    if (project.isLayerVisible(ArchitectLayer.pathwayLayerId)) {
      for (final fence in storey.siteFences.reversed) {
        if (!project.isElementVisible(
          fence.id,
          ArchitectLayer.pathwayLayerId,
        )) {
          continue;
        }
        if (fence.containsPoint(worldPoint, tolerance: hitTolerance)) {
          return fence.id;
        }
      }

      // 3. Pathways on active storey
      for (final pathway in storey.pathways.reversed) {
        if (!project.isElementVisible(
          pathway.id,
          ArchitectLayer.pathwayLayerId,
        )) {
          continue;
        }
        if (pathway.containsPoint(worldPoint, tolerance: hitTolerance)) {
          return pathway.id;
        }
      }
    }

    // 4. Proposed & Existing terrain elements (visible & interactive only on Site Plan)
    if (storey.isSite) {
      for (final (surface, layerId) in [
        (project.proposedTerrain, ArchitectLayer.terrainProposedLayerId),
        (project.existingTerrain, ArchitectLayer.terrainExistingLayerId),
      ]) {
        if (!project.isLayerVisible(layerId) || surface.isEmpty) continue;
        for (final spot in surface.spots.reversed) {
          if ((spot.position - worldPoint).distance <= hitTolerance * 1.4) {
            return spot.id;
          }
        }
        for (final contour in surface.contours.reversed) {
          if (_hitPolyline(
            contour.resolvedPolyline(samplesPerSpan: 8),
            worldPoint,
            hitTolerance,
            closed: contour.closed,
          )) {
            return contour.id;
          }
        }
        for (final boundary in surface.boundaries.reversed) {
          if (_hitPolyline(
            boundary.polygon,
            worldPoint,
            hitTolerance,
            closed: true,
          )) {
            return boundary.id;
          }
        }
      }
    }

    return null;
  }

  static bool isLandscapeElementId(ArchitectProject project, String id) {
    for (final storey in [project.activeStorey, ?project.siteStorey]) {
      if (storey.streets.any((s) => s.id == id) ||
          storey.pathways.any((p) => p.id == id) ||
          storey.vegetation.any((v) => v.id == id) ||
          storey.siteFences.any((f) => f.id == id)) {
        return true;
      }
    }
    return project.activeStorey.isSite && terrainStateOf(project, id) != null;
  }

// === SECTION: [SEC-07-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_TOOL_CORE_LOGIC] Core Operations & Helpers: `translateSelected`, `terrainStateOf`, `expandTerrainMemberIds`, `_containsTerrainElement` (4 methods) ---
  /// Expands any selected terrain boundary IDs into their full linked assemblies
  /// (contours, spots, flat pads, cutout holes) across Existing & Proposed surfaces.
  static Set<String> expandTerrainMemberIds(
    ArchitectProject project,
    Iterable<String> ids,
  ) {
    final set = ids.toSet();
    if (set.isEmpty) return const {};
    return {
      ...project.existingTerrain.expandMemberIds(set),
      ...project.proposedTerrain.expandMemberIds(set),
    };
  }

  static bool _containsTerrainElement(ArchitectTerrainSurface surface, String id) =>
      surface.boundaries.any((b) => b.id == id) ||
      surface.contours.any((c) => c.id == id) ||
      surface.spots.any((s) => s.id == id);

  static ArchitectTerrainState? terrainStateOf(
    ArchitectProject project,
    String id,
  ) {
    final proposed = _containsTerrainElement(project.proposedTerrain, id);
    final existing = _containsTerrainElement(project.existingTerrain, id);
    if (proposed &&
        (!existing || project.isLayerVisible(ArchitectLayer.terrainProposedLayerId))) {
      return ArchitectTerrainState.proposed;
    }
    return existing ? ArchitectTerrainState.existing : null;
  }

  static ({ArchitectTerrainState state, ArchitectTerrainBoundary pad})? flatPadOf(
    ArchitectProject project,
    String id,
  ) {
    final state = terrainStateOf(project, id);
    if (state == null) return null;
    final surface = state == ArchitectTerrainState.proposed
        ? project.proposedTerrain
        : project.existingTerrain;
    final pad = surface.boundaries.where(
      (b) => b.id == id && b.isFlatPad && !b.isHole,
    ).firstOrNull;
    return pad == null ? null : (state: state, pad: pad);
  }

  /// Absolute survey elevation assigned to the building's relative ±0.00.
  static double terrainDatumFor(
    ArchitectProject project,
    ArchitectTerrainState state,
  ) {
    final (surface, other) = state == ArchitectTerrainState.proposed
        ? (project.proposedTerrain, project.existingTerrain)
        : (project.existingTerrain, project.proposedTerrain);
    return surface.datumElevation.abs() > 1e-4
        ? surface.datumElevation
        : other.datumElevation;
  }

  static ArchitectProject setFlatPadElevation(
    ArchitectProject project,
    String id,
    double relativeElevation,
  ) {
    final hit = flatPadOf(project, id);
    if (hit == null || !relativeElevation.isFinite) {
      throw ArgumentError('Invalid flat pad elevation');
    }
    final elevation = double.parse(relativeElevation.toStringAsFixed(4));
    if (elevation == hit.pad.elevation) return project;
    final proposed = hit.state == ArchitectTerrainState.proposed;
    final surface = proposed ? project.proposedTerrain : project.existingTerrain;
    final next = surface.copyWith(
      boundaries: [
        for (final boundary in surface.boundaries)
          boundary.id == id ? boundary.copyWith(elevation: elevation) : boundary,
      ],
    );
    return project.copyWith(
      existingTerrain: proposed ? null : next,
      proposedTerrain: proposed ? next : null,
      updatedAt: DateTime.now(),
    );
  }

  static ({ArchitectProject project, String elementId})? changeTerrainState(
    ArchitectProject project,
    String id,
    ArchitectTerrainState state,
  ) {
    final current = terrainStateOf(project, id);
    if (current == null || current == state) return null;
    final toExisting = state == ArchitectTerrainState.existing;
    final source = toExisting ? project.proposedTerrain : project.existingTerrain;
    final target = toExisting ? project.existingTerrain : project.proposedTerrain;
    final moveIds = source.expandMemberIds({id});
    String resolveMigratedId(String oldId) {
      var nextId = oldId;
      for (var suffix = 1;
          _containsTerrainElement(target, nextId) ||
              (nextId != oldId && _containsTerrainElement(source, nextId));
          suffix++) {
        nextId = '$oldId-${state.name}-$suffix';
      }
      return nextId;
    }

    final idRemap = <String, String>{
      for (final oldId in moveIds) oldId: resolveMigratedId(oldId),
    };
    final targetId = idRemap[id] ?? id;
    ArchitectTerrainBoundary moveBoundary(ArchitectTerrainBoundary boundary) {
      final mappedHost = idRemap[boundary.hostBoundaryId];
      final hostId = boundary.isFlatPad && !boundary.isHole
          ? mappedHost ??
                target.resolveHostBoundaryIdForPoints(boundary.polygon)
          : mappedHost ?? boundary.hostBoundaryId;
      return boundary.copyWith(
        id: idRemap[boundary.id],
        hostBoundaryId: hostId,
        clearHostBoundaryId: hostId == null,
      );
    }

    final nextSource = _deleteFromSurface(source, moveIds);
    final nextTarget = target.copyWith(
      boundaries: [
        ...target.boundaries,
        for (final boundary in source.boundaries)
          if (moveIds.contains(boundary.id)) moveBoundary(boundary),
      ],
      contours: [
        ...target.contours,
        for (final contour in source.contours)
          if (moveIds.contains(contour.id))
            contour.copyWith(
              id: idRemap[contour.id],
              hostBoundaryId: contour.hostBoundaryId == null
                  ? null
                  : (idRemap[contour.hostBoundaryId] ??
                        contour.hostBoundaryId),
              elevation: contour.effectiveRelative(source.datumElevation),
              rawAbsoluteElevation: contour.rawAbsoluteElevation == null
                  ? null
                  : target.toAbsoluteElevation(
                      contour.effectiveRelative(source.datumElevation),
                    ),
            ),
      ],
      spots: [
        ...target.spots,
        for (final spot in source.spots)
          if (moveIds.contains(spot.id))
            spot.copyWith(
              id: idRemap[spot.id],
              hostBoundaryId: spot.hostBoundaryId == null
                  ? null
                  : (idRemap[spot.hostBoundaryId] ?? spot.hostBoundaryId),
              elevation: spot.effectiveRelative(source.datumElevation),
              rawAbsoluteElevation: spot.rawAbsoluteElevation == null
                  ? null
                  : target.toAbsoluteElevation(
                      spot.effectiveRelative(source.datumElevation),
                    ),
            ),
      ],
    );
    return (
      project: project.copyWith(
        existingTerrain: toExisting ? nextTarget : nextSource,
        proposedTerrain: toExisting ? nextSource : nextTarget,
        updatedAt: DateTime.now(),
      ),
      elementId: targetId,
    );
  }

  static ArchitectProject translateSelected({
    required ArchitectProject project,
    required Set<String> selectedIds,
    required Offset delta,
  }) {
    if (selectedIds.isEmpty || delta == Offset.zero) return project;
    final storey = project.landscapeTargetStorey;
    bool storeyChanged = false;

    final nextPathways = [
      for (final p in storey.pathways)
        if (selectedIds.contains(p.id))
          () {
            storeyChanged = true;
            return p.copyWith(
              points: [for (final pt in p.points) pt + delta],
            );
          }()
        else
          p,
    ];

    final nextVegetation = <ArchitectVegetationItem>[
      for (final v in storey.vegetation)
        if (selectedIds.contains(v.id))
          () {
            storeyChanged = true;
            return v.copyWith(
              position: v.position + delta,
              points: [for (final pt in v.points) pt + delta],
            );
          }()
        else
          v,
    ];

    final nextFences = [
      for (final f in storey.siteFences)
        if (selectedIds.contains(f.id))
          () {
            storeyChanged = true;
            return f.copyWith(
              points: [for (final pt in f.points) pt + delta],
            );
          }()
        else
          f,
    ];

    final nextStreets = [
      for (final s in storey.streets)
        if (selectedIds.contains(s.id))
          () {
            storeyChanged = true;
            return s.copyWith(
              points: [for (final pt in s.points) pt + delta],
            );
          }()
        else
          s,
    ];

    var updated = storeyChanged
        ? project.updateStorey(
            storey.copyWith(
              pathways: nextPathways,
              vegetation: nextVegetation,
              siteFences: nextFences,
              streets: nextStreets,
            ),
            recalculateAbove: false,
          )
        : project;

    updated = updated.copyWith(
      existingTerrain: _translateSurface(
        updated.existingTerrain,
        selectedIds,
        delta,
      ),
      proposedTerrain: _translateSurface(
        updated.proposedTerrain,
        selectedIds,
        delta,
      ),
    );
    return updated;
  }

// === SECTION: [SEC-08-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_TOOL_DELETE_SELECTED] Core Operations & Helpers: `deleteSelected`, `_deleteFromSurface`, `_hitPolyline`, `buildPathwaySegment` (12 methods) ---
  static ArchitectProject deleteSelected({
    required ArchitectProject project,
    required Set<String> selectedIds,
  }) {
    if (selectedIds.isEmpty) return project;
    final storey = project.landscapeTargetStorey;
    final nextStorey = storey.copyWith(
      pathways: storey.pathways
          .where((p) => !selectedIds.contains(p.id))
          .toList(),
      vegetation: storey.vegetation
          .where((v) => !selectedIds.contains(v.id))
          .toList(),
      siteFences: storey.siteFences
          .where((f) => !selectedIds.contains(f.id))
          .toList(),
      streets: storey.streets
          .where((s) => !selectedIds.contains(s.id))
          .toList(),
    );
    return project
        .updateStorey(nextStorey, recalculateAbove: false)
        .copyWith(
          existingTerrain: _deleteFromSurface(
            project.existingTerrain,
            selectedIds,
          ),
          proposedTerrain: _deleteFromSurface(
            project.proposedTerrain,
            selectedIds,
          ),
        );
  }

  static ArchitectTerrainSurface _translateSurface(
    ArchitectTerrainSurface surface,
    Set<String> selectedIds,
    Offset delta,
  ) => surface.translatedMembers(surface.expandMemberIds(selectedIds), delta);

  static ArchitectTerrainSurface _deleteFromSurface(
    ArchitectTerrainSurface surface,
    Set<String> selectedIds,
  ) {
    final ids = surface.expandMemberIds(selectedIds);
    final deletedHolePrefixes = [
      for (final b in surface.boundaries)
        if (ids.contains(b.id) && b.isHole) '${b.id}_pt_',
    ];
    return surface.copyWith(
      boundaries: surface.boundaries
          .where((b) => !ids.contains(b.id))
          .toList(),
      contours: surface.contours
          .where((c) => !ids.contains(c.id))
          .toList(),
      spots: surface.spots
          .where(
            (s) =>
                !ids.contains(s.id) &&
                !deletedHolePrefixes.any((prefix) => s.id.startsWith(prefix)),
          )
          .toList(),
    );
  }

  static bool _hitPolyline(
    List<Offset> pts,
    Offset p,
    double tol, {
    bool closed = false,
  }) {
    if (pts.length < 2) return false;
    final count = closed ? pts.length : pts.length - 1;
    for (int i = 0; i < count; i++) {
      final a = pts[i];
      final b = pts[(i + 1) % pts.length];
      final ab = b - a;
      final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
      final t = lenSq < 1e-9
          ? 0.0
          : (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq).clamp(
              0.0,
              1.0,
            );
      final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
      if ((p - proj).distance <= tol) return true;
    }
    return false;
  }

  // ===========================================================================
  // PROPERTY SYNCHRONIZATION WITH SELECTED ELEMENT
  // ===========================================================================

  /// Commits a linear pathway segment from [draftPoints.last] to [endPoint],
  /// optionally applying automatic corner Chamfer/Fillet with the previous
  /// segment in the chain.
  ArchitectProject? commitPathwayDraftSegment({
    required ArchitectProject project,
    required Offset endPoint,
    bool? continueChain,
    double arcBulge = 0.0,
  }) {
    if (draftPoints.isEmpty) return null;
    final a = draftPoints.last;
    if ((endPoint - a).distance < 0.05) return null;
    final nowMicros = DateTime.now().microsecondsSinceEpoch;
    final seg = buildPathwaySegment(
      id: 'path_$nowMicros',
      start: a,
      end: endPoint,
      arcBulge: arcBulge,
    );
    final storey = project.landscapeTargetStorey;
    var nextPathways = <ArchitectPathway>[...storey.pathways, seg];
    var activeSegId = seg.id;

    if (lastDraftedPathwayId != null &&
        arcBulge.abs() < 1e-4 &&
        pathwayCornerMode != PathwayDraftCornerMode.none) {
      final prev = storey.pathways
          .where((p) => p.id == lastDraftedPathwayId && p.isSegment && !p.isCurved)
          .firstOrNull;
      if (prev != null) {
        final res = pathwayCornerMode == PathwayDraftCornerMode.fillet
            ? ArchitectChamferFillet.pathwayPairFillet(
                prev,
                seg,
                radius: pathwayDraftFilletRadius,
              )
            : ArchitectChamferFillet.pathwayPairChamfer(
                prev,
                seg,
                distance: pathwayDraftChamferDistance,
              );
        if (res != null) {
          nextPathways = [
            for (final p in storey.pathways)
              p.id == prev.id ? res.pathwayA : p,
            res.connector,
            res.pathwayB,
          ];
          activeSegId = res.pathwayB.id;
        }
      }
    }

    final chain = continueChain ?? pathwayChained;
    pathwayDraftArcBulge = 0.0;
    if (chain) {
      draftPoints
        ..clear()
        ..add(endPoint);
      lastDraftedPathwayId = activeSegId;
    } else {
      draftPoints.clear();
      lastDraftedPathwayId = null;
    }
    notifyListeners();
    return project.updateStorey(
      storey.copyWith(pathways: nextPathways),
      recalculateAbove: false,
    );
  }

  ArchitectPathway buildPathwaySegment({
    required String id,
    required Offset start,
    required Offset end,
    double arcBulge = 0.0,
  }) => ArchitectPathway(
    id: id,
    points: [start, end],
    width: pathwayWidth,
    curbMode: pathwayCurbMode,
    curbWidth: pathwayCurbWidth,
    curbHeight: pathwayCurbHeight,
    material: pathwayMaterial,
    referenceLine: pathwayReferenceLine,
    arcBulge: arcBulge,
    autoStairs: pathwayAutoStairs,
    closed: false,
  );

  void loadFromPathway(ArchitectPathway pathway) {
    pathwayWidth = pathway.width;
    pathwayCurbMode = pathway.curbMode;
    pathwayCurbWidth = pathway.curbWidth;
    pathwayCurbHeight = pathway.curbHeight;
    pathwayMaterial = pathway.material;
    pathwayClosed = pathway.closed;
    pathwayReferenceLine = pathway.referenceLine;
    pathwayAutoStairs = pathway.autoStairs;
    notifyListeners();
  }

  void loadFromStreet(ArchitectStreet street) {
    streetRoadWidth = street.roadWidth;
    streetCurbWidth = street.curbWidth;
    streetCurbHeight = street.curbHeight;
    streetHasLeftSidewalk = street.hasLeftSidewalk;
    streetLeftSidewalkWidth = street.leftSidewalkWidth;
    streetHasRightSidewalk = street.hasRightSidewalk;
    streetRightSidewalkWidth = street.rightSidewalkWidth;
    streetMarkingStyle = street.markingStyle;
    streetMarkingWidth = street.markingWidth;
    streetRoadMaterial = street.roadMaterial;
    streetSidewalkMaterial = street.sidewalkMaterial;
    streetClosed = street.closed;
    notifyListeners();
  }

  void loadFromFence(ArchitectSiteFence fence) {
    fencePreset = fence.preset;
    fenceHeight = fence.height;
    fenceThickness = fence.thickness;
    fencePierSpacing = fence.pierSpacing;
    fenceSlopeMode = fence.slopeMode;
    notifyListeners();
  }

  void loadFromVegetation(ArchitectVegetationItem veg) {
    plantSpecies = veg.species;
    plantCrownDiameter = veg.crownDiameter;
    plantHeight = veg.height;
    hedgeWidth = veg.hedgeWidth;
    notifyListeners();
  }

  void loadFromTerrainBoundary(ArchitectTerrainBoundary bnd, ArchitectTerrainState state, {double datum = 0.0}) {
    terrainState = state;
    terrainMode = bnd.isHole
        ? ArchitectTerrainDraftMode.hole
        : (bnd.isFlatPad
            ? ArchitectTerrainDraftMode.pad
            : ArchitectTerrainDraftMode.boundary);
    terrainElevation = bnd.elevation;
    terrainDatumElevation = datum;
    contourAbsoluteElevation = bnd.elevation + datum;
    notifyListeners();
  }

  void loadFromTerrainContour(ArchitectTerrainContour cnt, ArchitectTerrainState state, {double datum = 0.0}) {
    terrainState = state;
    terrainMode = ArchitectTerrainDraftMode.contour;
    terrainElevation = cnt.elevation;
    terrainDatumElevation = datum;
    contourAbsoluteElevation = cnt.effectiveAbsolute(datum);
    contourClosed = cnt.closed;
    contourMajor = cnt.isMajor;
    notifyListeners();
  }

  void loadFromTerrainSpot(ArchitectTerrainSpot spot, ArchitectTerrainState state, {double datum = 0.0}) {
    terrainState = state;
    terrainMode = ArchitectTerrainDraftMode.spot;
    terrainElevation = spot.elevation;
    terrainDatumElevation = datum;
    contourAbsoluteElevation = spot.effectiveAbsolute(datum);
    notifyListeners();
  }

  // ===========================================================================
  // 90° ORTHOGONAL & PERPENDICULAR SNAPPING
  // ===========================================================================

// === SECTION: [SEC-09-ANALYSIS] ENGINEERING ANALYSIS & VERIFICATION ===
// --- SUBSECTION: [TAG:ARCH_TOOL_STRUCT_ANALYSIS] Engineering Analysis & Verification: `resolvePadDraftGuides`, `resolvePadVertexRightAngle`, `_padNormal` (3 methods) ---
  static ArchitectPadGuide? resolvePadDraftGuides({
    required List<Offset> points,
    required Offset raw,
    required double tolerance,
  }) {
    if (points.isEmpty) return null;
    final first = points.first;
    final last = points.last;
    bool within(Offset p) =>
        (p - raw).distanceSquared <= tolerance * tolerance &&
        (p - last).distanceSquared > 1e-8 &&
        (p - first).distanceSquared > 1e-8;

    final firstEdge = points.length >= 2 ? points[1] - first : Offset.zero;
    Offset project(Offset origin, Offset direction) =>
        origin +
        direction *
            BimLineGeometry.parameter(
              raw,
              origin,
              origin + direction,
              finite: false,
            );
    if (points.length >= 2) {
      final previous = points[points.length - 2];
      final perpendicular = _padNormal(last - previous);
      if (perpendicular != Offset.zero) {
        Offset? corner;
        if (points.length >= 3) {
          for (final axis in [firstEdge, _padNormal(firstEdge)]) {
            final candidate = BimLineGeometry.intersection(
              last,
              last + perpendicular,
              first,
              first + axis,
            );
            if (candidate != null &&
                within(candidate) &&
                (corner == null ||
                    (candidate - raw).distanceSquared <
                        (corner - raw).distanceSquared)) {
              corner = candidate;
            }
          }
        }
        if (corner != null) {
          return (
            point: corner,
            guides: [(last, corner), (first, corner)],
            degrees: 90,
          );
        }
        final rightAngle = project(last, perpendicular);
        if (within(rightAngle)) {
          return (
            point: rightAngle,
            guides: [(previous, last), (last, rightAngle)],
            degrees: 90,
          );
        }
      }
    }

    ArchitectPadGuide? best;
    for (final anchor in [last, if (first != last) first]) {
      for (final (axis, degrees) in [
        (const Offset(1, 0), 0),
        (const Offset(0, 1), 90),
        if (anchor == first && first != last) ...[
          (firstEdge, null),
          (_padNormal(firstEdge), null),
        ],
      ]) {
        if (axis.distanceSquared < 1e-8) continue;
        final point = project(anchor, axis);
        if (!within(point) ||
            (best != null &&
                (point - raw).distanceSquared >=
                    (best.point - raw).distanceSquared)) {
          continue;
        }
        final direction = point - anchor;
        best = (
          point: point,
          guides: [(anchor - direction * 0.2, point + direction * 0.2)],
          degrees: anchor == last ? degrees : null,
        );
      }
    }
    return best;
  }

  static ArchitectPadGuide? resolvePadVertexRightAngle({
    required List<Offset> polygon,
    required int vertex,
    required Offset raw,
    required double tolerance,
  }) {
    final n = polygon.length;
    final previous = polygon[(vertex + n - 1) % n];
    final next = polygon[(vertex + 1) % n];
    Offset? best;
    void consider(Offset? point) {
      if (point == null ||
          (point - raw).distanceSquared > tolerance * tolerance ||
          (point - previous).distanceSquared < 1e-8 ||
          (point - next).distanceSquared < 1e-8 ||
          (best != null &&
              (point - raw).distanceSquared >= (best! - raw).distanceSquared)) {
        return;
      }
      best = point;
    }

    for (final axis in [
      const Offset(1, 0),
      previous - polygon[(vertex + n - 2) % n],
      polygon[(vertex + 2) % n] - next,
    ]) {
      final normal = _padNormal(axis);
      consider(
        BimLineGeometry.intersection(
          previous,
          previous + axis,
          next,
          next + normal,
        ),
      );
      consider(
        BimLineGeometry.intersection(
          previous,
          previous + normal,
          next,
          next + axis,
        ),
      );
    }
    if (best == null) {
      // A corner is perpendicular precisely on the circle with its neighbors
      // as diameter endpoints.
      final center = (previous + next) / 2;
      final radial = raw - center;
      if (radial.distanceSquared > 1e-8) {
        consider(
          center +
              radial * ((next - previous).distance / (2 * radial.distance)),
        );
      }
    }
    final point = best;
    return point == null
        ? null
        : (
            point: point,
            guides: [(previous, point), (point, next)],
            degrees: 90,
          );
  }

  static Offset _padNormal(Offset direction) =>
      Offset(-direction.dy, direction.dx);

  /// Calculates magnetic orthogonal ($0^\circ, 90^\circ, 180^\circ, 270^\circ$) and
  /// perpendicular ($90^\circ$ relative to previous segment) snapping guides for drafting.
  static (Offset snappedPoint, String? label, List<(Offset, Offset)> guides) resolveDraftSnapping({
    required List<Offset> points,
    required Offset rawPoint,
    required double toleranceMeters,
  }) {
    if (points.isEmpty) return (rawPoint, null, const []);
    final anchor = points.last;
    final delta = rawPoint - anchor;
    final dist = delta.distance;
    if (dist < 1e-4) return (anchor, null, const []);

    final candidates = <({Offset point, String label, List<(Offset, Offset)> guides, double diff})>[];

    // 1. Perpendicular (90 deg) relative to previous segment (if >= 2 points)
    if (points.length >= 2) {
      final prev = points[points.length - 2];
      final seg = anchor - prev;
      final segLen = seg.distance;
      if (segLen > 1e-4) {
        final uSeg = seg / segLen;
        // Two perpendicular normals: left and right
        final normals = [Offset(-uSeg.dy, uSeg.dx), Offset(uSeg.dy, -uSeg.dx)];
        for (final n in normals) {
          final projDist = delta.dx * n.dx + delta.dy * n.dy;
          if (projDist > 0) {
            final projPoint = anchor + n * projDist;
            final dErr = (rawPoint - projPoint).distance;
            if (dErr <= toleranceMeters) {
              final guideSpan = math.max(projDist * 1.5, 4.0);
              candidates.add((
                point: projPoint,
                label: '90° ⊥',
                guides: [(anchor - n * (guideSpan * 0.2), anchor + n * guideSpan)],
                diff: dErr,
              ));
            }
          }
        }
      }
    }

    // 2. Global orthogonal axes (0°, 90°, 180°, 270°)
    for (final (dir, deg) in [
      (const Offset(1, 0), '0°'),
      (const Offset(0, 1), '90°'),
      (const Offset(-1, 0), '180°'),
      (const Offset(0, -1), '270°'),
    ]) {
      final projDist = delta.dx * dir.dx + delta.dy * dir.dy;
      if (projDist > 0) {
        final projPoint = anchor + dir * projDist;
        final dErr = (rawPoint - projPoint).distance;
        if (dErr <= toleranceMeters) {
          final guideSpan = math.max(projDist * 1.5, 4.0);
          candidates.add((
            point: projPoint,
            label: deg,
            guides: [(anchor - dir * (guideSpan * 0.2), anchor + dir * guideSpan)],
            diff: dErr,
          ));
        }
      }
    }

    if (candidates.isEmpty) return (rawPoint, null, const []);
    candidates.sort((a, b) => a.diff.compareTo(b.diff));
    final best = candidates.first;
    return (best.point, best.label, best.guides);
  }

  /// Splits a polyline chain into two sub-chains along the intersection with cut line [cutStart]->[cutEnd].
  static (List<Offset>, List<Offset>)? splitPolyline(
    List<Offset> points,
    Offset cutStart,
    Offset cutEnd,
  ) {
    if (points.length < 2) return null;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final hit = BimLineGeometry.intersection(
        cutStart,
        cutEnd,
        a,
        b,
        firstFinite: false,
        secondFinite: true,
      );
      if (hit != null && (hit - a).distance > 1e-3 && (hit - b).distance > 1e-3) {
        final part1 = [...points.sublist(0, i + 1), hit];
        final part2 = [hit, ...points.sublist(i + 1)];
        return (part1, part2);
      }
    }
    return null;
  }
}
