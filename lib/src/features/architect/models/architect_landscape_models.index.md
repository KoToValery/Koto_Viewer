# Architect Landscape Models — Reference & Navigation Map
> **Path**: `lib/src/features/architect/models/architect_landscape_models.dart`  
> **Primary class**: `ArchitectTerrainSurface` (+7 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/models/architect_landscape_models.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_LANDSCA_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-MODELS]` | `[TAG:ARCH_LANDSCA_TERRAINE]` | Declarations: `terrainElevationUnit`, `ArchitectTerrainState`, `ArchitectTerrainDraftMode`, `ArchitectTerrainEdgeTransition` (+3 more) |
| `[SEC-02-ARCHITEC]` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Declarations: `ArchitectTerrainSurface` |
| `[SEC-03-MODELS]` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | Declarations: `ArchitectPathwayCurbMode`, `ArchitectPavingMaterial`, `ArchitectPathway`, `ArchitectPlantSpecies` (+3 more) |
| `[SEC-04-MODELS]` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | Declarations: `ArchitectFenceSlopeMode`, `ArchitectSiteFence`, `ArchitectRoadMarkingStyle`, `ArchitectStreet` |

---

## 3. Classes, Enums & Top-Level Declarations

Proposed flat pads can store `ArchitectTerrainEdgeTransition.automatic` and
individual `ArchitectTerrainBoundary.edgeOverrides`. `copyWith` preserves
overrides on surviving and split edges. Resolved transitions are derived by
`ArchitectAutomaticPadTransitions` from the current terrain and terraces.

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `terrainElevationUnit` | function | 0 | `BimDistanceUnit terrainElevationUnit(` |
| `ArchitectTerrainState` | enum | 0 | `enum ArchitectTerrainState` |
| `ArchitectTerrainDraftMode` | enum | 0 | `enum ArchitectTerrainDraftMode` |
| `ArchitectTerrainEdgeTransition` | enum | 0 | `enum ArchitectTerrainEdgeTransition` |
| `ArchitectTerrainBoundary` | class | 19 | `class ArchitectTerrainBoundary` |
| `ArchitectTerrainContour` | class | 15 | `class ArchitectTerrainContour` |
| `ArchitectTerrainSpot` | class | 11 | `class ArchitectTerrainSpot` |
| `ArchitectTerrainSurface` | class | 36 | `class ArchitectTerrainSurface` |
| `ArchitectPathwayCurbMode` | enum | 0 | `enum ArchitectPathwayCurbMode` |
| `ArchitectPavingMaterial` | enum | 0 | `enum ArchitectPavingMaterial` |
| `ArchitectPathway` | class | 21 | `class ArchitectPathway` |
| `ArchitectPlantSpecies` | enum | 0 | `enum ArchitectPlantSpecies` |
| `ArchitectVegetationPlacementMode` | enum | 0 | `enum ArchitectVegetationPlacementMode` |
| `ArchitectVegetationItem` | class | 17 | `class ArchitectVegetationItem` |
| `ArchitectSiteFencePreset` | enum | 0 | `enum ArchitectSiteFencePreset` |
| `ArchitectFenceSlopeMode` | enum | 0 | `enum ArchitectFenceSlopeMode` |
| `ArchitectSiteFence` | class | 18 | `class ArchitectSiteFence` |
| `ArchitectRoadMarkingStyle` | enum | 0 | `enum ArchitectRoadMarkingStyle` |
| `ArchitectStreet` | class | 28 | `class ArchitectStreet` |

---

## 4. Method & Action Directory (64 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `terrainElevationUnit` | `(top-level)` | `[TAG:ARCH_LANDSCA_TERRAINE]` | BimDistanceUnit terrainElevationUnit( |
| `ArchitectTerrainBoundary` | `ArchitectTerrainBoundary` | `[TAG:ARCH_LANDSCA_TERRAINE]` | const ArchitectTerrainBoundary({ required this.id, required this.polygon, t |
| `vertexElevationAt` | `ArchitectTerrainBoundary` | `[TAG:ARCH_LANDSCA_TERRAINE]` | double vertexElevationAt(int index) |
| `containsPoint` | `ArchitectTerrainBoundary` | `[TAG:ARCH_LANDSCA_TERRAINE]` | bool containsPoint(Offset point) |
| `copyWith` | `ArchitectTerrainBoundary` | `[TAG:ARCH_LANDSCA_TERRAINE]` | ArchitectTerrainBoundary copyWith({ String? id, List<Offset>? polygon, doub |
| `toJson` | `ArchitectTerrainBoundary` | `[TAG:ARCH_LANDSCA_TERRAINE]` | Map<String, dynamic> toJson() => |
| `ArchitectTerrainBoundary.fromJson` | `ArchitectTerrainBoundary` | `[TAG:ARCH_LANDSCA_TERRAINE]` | factory ArchitectTerrainBoundary.fromJson(Map<String, dynamic> json) |
| `ArchitectTerrainContour` | `ArchitectTerrainContour` | `[TAG:ARCH_LANDSCA_TERRAINE]` | const ArchitectTerrainContour({ required this.id, required this.points, req |
| `resolvedPolyline` | `ArchitectTerrainContour` | `[TAG:ARCH_LANDSCA_TERRAINE]` | Returns exact 1:1 points for CAD-extracted contours, or sampled Catmull-Rom |
| `effectiveAbsolute` | `ArchitectTerrainContour` | `[TAG:ARCH_LANDSCA_TERRAINE]` | double effectiveAbsolute(double datum) |
| `effectiveRelative` | `ArchitectTerrainContour` | `[TAG:ARCH_LANDSCA_TERRAINE]` | double effectiveRelative(double datum) |
| `copyWith` | `ArchitectTerrainContour` | `[TAG:ARCH_LANDSCA_TERRAINE]` | ArchitectTerrainContour copyWith({ String? id, List<Offset>? points, double |
| `toJson` | `ArchitectTerrainContour` | `[TAG:ARCH_LANDSCA_TERRAINE]` | Map<String, dynamic> toJson() => |
| `ArchitectTerrainContour.fromJson` | `ArchitectTerrainContour` | `[TAG:ARCH_LANDSCA_TERRAINE]` | factory ArchitectTerrainContour.fromJson(Map<String, dynamic> json) |
| `ArchitectTerrainSpot` | `ArchitectTerrainSpot` | `[TAG:ARCH_LANDSCA_TERRAINE]` | const ArchitectTerrainSpot({ required this.id, required this.position, requ |
| `effectiveAbsolute` | `ArchitectTerrainSpot` | `[TAG:ARCH_LANDSCA_TERRAINE]` | double effectiveAbsolute(double datum) |
| `effectiveRelative` | `ArchitectTerrainSpot` | `[TAG:ARCH_LANDSCA_TERRAINE]` | double effectiveRelative(double datum) |
| `copyWith` | `ArchitectTerrainSpot` | `[TAG:ARCH_LANDSCA_TERRAINE]` | ArchitectTerrainSpot copyWith({ String? id, Offset? position, double? eleva |
| `toJson` | `ArchitectTerrainSpot` | `[TAG:ARCH_LANDSCA_TERRAINE]` | Map<String, dynamic> toJson() => |
| `ArchitectTerrainSpot.fromJson` | `ArchitectTerrainSpot` | `[TAG:ARCH_LANDSCA_TERRAINE]` | factory ArchitectTerrainSpot.fromJson(Map<String, dynamic> json) |
| `ArchitectTerrainSurface` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | const ArchitectTerrainSurface({ this.id = '', this.state = ArchitectTerrain |
| `toRelativeElevation` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | double toRelativeElevation(double absZ) |
| `toAbsoluteElevation` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | double toAbsoluteElevation(double relZ) |
| `resolveHostBoundaryIdForPoint` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Resolves the hosting outer terrain boundary ID for [point], returning the |
| `resolveHostBoundaryIdForPoints` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Resolves the hosting outer terrain boundary ID for a polyline/polygon chain |
| `_belongsToOuter` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | bool _belongsToOuter( String? explicitHostId, List<Offset> pts, ArchitectTe |
| `memberIdsForBoundary` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Returns [boundaryId] plus all linked child members (contours, spots, |
| `expandMemberIds` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Expands any terrain boundary IDs in [ids] into their full linked assemblies |
| `adoptingUnlinkedMembersFor` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Links unowned contours, spots, pads, and holes enclosed by a newly added |
| `translatedMembers` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Translates every boundary, contour, and spot matching [ids] by [delta]. |
| `withDatumElevation` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Updates the building ±0.00 datum (in absolute survey meters) and |
| `absoluteDatum` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Optional absolute building datum, including an explicitly entered sea-level zero |
| `cloneAsProposed` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Clones this surface as a Proposed terrain with independent element IDs, |
| `withHoleVertexSpots` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Creates editable spot elevations ([ArchitectTerrainSpot]) at each vertex |
| `syncHoleVertexSpots` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Moves existing vertex spots along with their edited opening polygon corners |
| `appendSpotForInsertedPoint` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Appends a single editable spot for an inserted vertex on a terrain hole. |
| `ArchitectTerrainSurface.fromGeodeticSurvey` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Creates an [ArchitectTerrainSurface] from an imported [ArchitectGeodeticSur |
| `evaluateElevationAt` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Evaluates the terrain elevation Z at [point] in model coordinates. |
| `sliceProfileSegments` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Slices this 2.5D terrain along the ray from [start] to [end]. |
| `_closestPointOnSegment` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | static Offset _closestPointOnSegment(Offset p, Offset a, Offset b) |
| `_raySegmentIntersectionStation` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | static double? _raySegmentIntersectionStation( Offset origin, Offset dir, d |
| `copyWith` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | ArchitectTerrainSurface copyWith({ String? id, ArchitectTerrainState? state |
| `toJson` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | Map<String, dynamic> toJson() => |
| `ArchitectTerrainSurface.fromJson` | `ArchitectTerrainSurface` | `[TAG:ARCH_LANDSCA_ARCHITEC]` | factory ArchitectTerrainSurface.fromJson(Map<String, dynamic> json) |
| `ArchitectPathway` | `ArchitectPathway` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | const ArchitectPathway({ required this.id, required this.points, this.close |
| `offsetChain` | `ArchitectPathway` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | Computes the offset polyline at signed perpendicular distance [offset] |
| `containsPoint` | `ArchitectPathway` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | bool containsPoint(Offset point, |
| `copyWith` | `ArchitectPathway` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | ArchitectPathway copyWith({ String? id, List<Offset>? points, bool? closed, |
| `toJson` | `ArchitectPathway` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | Map<String, dynamic> toJson() => |
| `ArchitectPathway.fromJson` | `ArchitectPathway` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | factory ArchitectPathway.fromJson(Map<String, dynamic> json) |
| `ArchitectVegetationItem` | `ArchitectVegetationItem` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | const ArchitectVegetationItem({ required this.id, this.species = ArchitectP |
| `containsPoint` | `ArchitectVegetationItem` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | bool containsPoint(Offset point, |
| `copyWith` | `ArchitectVegetationItem` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | ArchitectVegetationItem copyWith({ String? id, ArchitectPlantSpecies? speci |
| `toJson` | `ArchitectVegetationItem` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | Map<String, dynamic> toJson() => |
| `ArchitectVegetationItem.fromJson` | `ArchitectVegetationItem` | `[TAG:ARCH_LANDSCA_ARCHITEC_2]` | factory ArchitectVegetationItem.fromJson(Map<String, dynamic> json) |
| `ArchitectSiteFence` | `ArchitectSiteFence` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | const ArchitectSiteFence({ required this.id, required this.points, this.clo |
| `containsPoint` | `ArchitectSiteFence` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | bool containsPoint(Offset point, |
| `copyWith` | `ArchitectSiteFence` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | ArchitectSiteFence copyWith({ String? id, List<Offset>? points, bool? close |
| `toJson` | `ArchitectSiteFence` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | Map<String, dynamic> toJson() => |
| `ArchitectSiteFence.fromJson` | `ArchitectSiteFence` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | factory ArchitectSiteFence.fromJson(Map<String, dynamic> json) |
| `ArchitectStreet` | `ArchitectStreet` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | const ArchitectStreet({ required this.id, required this.points, this.closed |
| `containsPoint` | `ArchitectStreet` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | bool containsPoint(Offset point, |
| `copyWith` | `ArchitectStreet` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | ArchitectStreet copyWith({ String? id, List<Offset>? points, bool? closed,  |
| `toJson` | `ArchitectStreet` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | Map<String, dynamic> toJson() => |
| `ArchitectStreet.fromJson` | `ArchitectStreet` | `[TAG:ARCH_LANDSCA_ARCHITEC_3]` | factory ArchitectStreet.fromJson(Map<String, dynamic> json) |

---

## 5. Key State Fields & Controllers Registry (102 fields)

- `id` (`String`)
- `polygon` (`List<Offset>`)
- `elevation` (`double`)
- `vertexElevations` (`List<double>?`)
- `isFlatPad` (`bool`)
- `isHole` (`bool`)
- `autoInterpolateElevation` (`bool`)
- `edgeTransition` (`ArchitectTerrainEdgeTransition?`)
- `slopeRatio` (`double`)
- `hostBoundaryId` (`String?`)
- `isCutoutPad` (`bool`)
- `effectiveEdgeTransition` (`ArchitectTerrainEdgeTransition`) — Effective edge transition: Flat pads and explicit-elevation boundaries
- `bounds` (`Rect`)
- `id` (`String`)
- `points` (`List<Offset>`)
- `elevation` (`double`)
- `rawAbsoluteElevation` (`double?`)
- `closed` (`bool`)
- `isMajor` (`bool`)
- `isSpline` (`bool`)
- `hostBoundaryId` (`String?`)
- `id` (`String`)
- `position` (`Offset`)
- `elevation` (`double`)
- `rawAbsoluteElevation` (`double?`)
- `hostBoundaryId` (`String?`)
- `id` (`String`)
- `state` (`ArchitectTerrainState`)
- `datumElevation` (`double`)
- `contourInterval` (`double`)
- `contourIntervalManual` (`bool`)
- `boundaries` (`List<ArchitectTerrainBoundary>`)
- `contours` (`List<ArchitectTerrainContour>`)
- `spots` (`List<ArchitectTerrainSpot>`)
- `isEmpty` (`bool`)
- `isNotEmpty` (`bool`)
- `hasOuterBoundary` (`bool`)
- `outerBoundaries` (`List<ArchitectTerrainBoundary>`)
- `bounds` (`Rect?`)
- `id` (`String`)
- `points` (`List<Offset>`)
- `closed` (`bool`)
- `width` (`double`)
- `curbMode` (`ArchitectPathwayCurbMode`)
- `slopeMode` (`ArchitectFenceSlopeMode`)
- *+57 additional fields in source*
