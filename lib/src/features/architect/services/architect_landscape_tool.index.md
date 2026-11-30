# Architect Landscape Tool — Reference & Navigation Map
> **Path**: `lib/src/features/architect/services/architect_landscape_tool.dart`  
> **Primary class**: `ArchitectLandscapeTool` (+1 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/services/architect_landscape_tool.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_TOOL_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-MODELS]` | `[TAG:ARCH_TOOL_ARCHITEC]` | Declarations: `ArchitectPadGuide`, `ArchitectPickedContourCandidate` |
| `[SEC-02-STATE]` | `[TAG:ARCH_TOOL_STATE]` | `ArchitectLandscapeTool` state fields (45 fields: `terrainState`, `terrainMode`, `terrainElevation`, `terrainDatumElevation`, `contourInterval`) |
| `[SEC-03-COMMITS]` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | Placement & Geometry Commit Handlers: `applySpeciesDefaults`, `applyFencePresetDefaults`, `canCommit`, `canCloseDraftToStart` (11 methods) |
| `[SEC-04-TOUCH]` | `[TAG:ARCH_TOOL_TOUCH_INPUT]` | Pointer & Gesture Dispatch: `handleTap` (1 methods) |
| `[SEC-05-COMMITS]` | `[TAG:ARCH_TOOL_COMMIT_DRAFT]` | Placement & Geometry Commit Handlers: `commitDraft` (1 methods) |
| `[SEC-06-HITS]` | `[TAG:ARCH_TOOL_HIT_TESTING]` | Hit Testing & Candidate Picking: `hitTestLandscapeElement`, `syncTerrainFromGeodesy`, `updateSurfaceContourInterval`, `_updateSurface` (9 methods) |
| `[SEC-07-CORE]` | `[TAG:ARCH_TOOL_CORE_LOGIC]` | Core Operations & Helpers: `translateSelected`, `terrainStateOf`, `expandTerrainMemberIds`, `_containsTerrainElement` (4 methods) |
| `[SEC-08-CORE]` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | Core Operations & Helpers: `deleteSelected`, `_deleteFromSurface`, `_hitPolyline`, `buildPathwaySegment` (12 methods) |
| `[SEC-09-ANALYSIS]` | `[TAG:ARCH_TOOL_STRUCT_ANALYSIS]` | Engineering Analysis & Verification: `resolvePadDraftGuides`, `resolvePadVertexRightAngle`, `_padNormal` (3 methods) |

---

## 3. Classes, Enums & Top-Level Declarations

`terrainPad` uses the terrain boundary commit and host resolution for its
polygon. `flatPadOf`, `terrainDatumFor`, and `setFlatPadElevation` share
datum conversion and elevation updates between plan and section.

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `ArchitectPadGuide` | typedef | 0 | `typedef ArchitectPadGuide = (` |
| `ArchitectPickedContourCandidate` | class | 6 | `class ArchitectPickedContourCandidate` |
| `ArchitectLandscapeTool` | class | 86 | `class ArchitectLandscapeTool extends ChangeNotifier` |

---

## 4. Method & Action Directory (42 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `ArchitectPickedContourCandidate` | `ArchitectPickedContourCandidate` | `[TAG:ARCH_TOOL_ARCHITEC]` | const ArchitectPickedContourCandidate({ required this.points, this.closed = |
| `isPickingContour` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | True when the active tool/mode picks an existing/underlay contour with the  |
| `canCloseDraftToStart` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | True when tapping near the first draft point closes/commits the drafted loo |
| `isClosedPolygonDraft` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | True when drafting an orthogonal/polygonal closed boundary (not a spline co |
| `notifyListeners` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | void notifyListeners() |
| `notifyChanged` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | Notifies attached listeners after external property mutations. |
| `clearDraft` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | void clearDraft() |
| `setPickedContourPreview` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | void setPickedContourPreview(ArchitectPickedContourCandidate? candidate) |
| `undoLastPoint` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | void undoLastPoint() |
| `applySpeciesDefaults` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | void applySpeciesDefaults(ArchitectPlantSpecies species) |
| `applyFencePresetDefaults` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | void applyFencePresetDefaults(ArchitectSiteFencePreset preset) |
| `canCommit` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_HANDLERS]` | bool canCommit(String toolName) |
| `handleTap` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_TOUCH_INPUT]` | Handles a canvas tap in world coordinates. |
| `commitDraft` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_COMMIT_DRAFT]` | Commits the current multi-point [draftPoints] chain and clears the draft. |
| `syncTerrainFromGeodesy` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | Synchronizes `existingTerrain` (and `proposedTerrain` if empty) from `proje |
| `_resolvedDatum` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | double _resolvedDatum(ArchitectProject project) |
| `_targetSurface` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | ArchitectTerrainSurface _targetSurface(ArchitectProject project) |
| `_updateSurface` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | ArchitectProject _updateSurface( ArchitectProject project, ArchitectTerrain |
| `cloneExistingToProposed` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | Clones `existingTerrain` into `proposedTerrain` (1-click Proposed from Exis |
| `updateSurfaceDatum` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | Updates the building ±0.00 datum elevation on both Existing and Proposed |
| `updateSurfaceContourInterval` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | static ArchitectProject updateSurfaceContourInterval( ArchitectProject proj |
| `hitTestLandscapeElement` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | static String? hitTestLandscapeElement( |
| `isLandscapeElementId` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_HIT_TESTING]` | static bool isLandscapeElementId(ArchitectProject project, String id) |
| `expandTerrainMemberIds` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_CORE_LOGIC]` | Expands any selected terrain boundary IDs into their full linked assemblies |
| `_containsTerrainElement` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_CORE_LOGIC]` | static bool _containsTerrainElement(ArchitectTerrainSurface surface, String |
| `terrainStateOf` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_CORE_LOGIC]` | static ArchitectTerrainState? terrainStateOf( ArchitectProject project, Str |
| `translateSelected` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_CORE_LOGIC]` | static ArchitectProject translateSelected( |
| `deleteSelected` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | static ArchitectProject deleteSelected( |
| `_translateSurface` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | static ArchitectTerrainSurface _translateSurface( ArchitectTerrainSurface s |
| `_deleteFromSurface` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | static ArchitectTerrainSurface _deleteFromSurface( ArchitectTerrainSurface  |
| `_hitPolyline` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | static bool _hitPolyline( List<Offset> pts, Offset p, double tol, |
| `buildPathwaySegment` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | ArchitectPathway buildPathwaySegment({ required String id, required Offset  |
| `loadFromPathway` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | void loadFromPathway(ArchitectPathway pathway) |
| `loadFromStreet` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | void loadFromStreet(ArchitectStreet street) |
| `loadFromFence` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | void loadFromFence(ArchitectSiteFence fence) |
| `loadFromVegetation` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | void loadFromVegetation(ArchitectVegetationItem veg) |
| `loadFromTerrainBoundary` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | void loadFromTerrainBoundary(ArchitectTerrainBoundary bnd, ArchitectTerrain |
| `loadFromTerrainContour` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | void loadFromTerrainContour(ArchitectTerrainContour cnt, ArchitectTerrainSt |
| `loadFromTerrainSpot` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_DELETE_SELECTED]` | void loadFromTerrainSpot(ArchitectTerrainSpot spot, ArchitectTerrainState s |
| `resolvePadDraftGuides` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_STRUCT_ANALYSIS]` | static ArchitectPadGuide? resolvePadDraftGuides( |
| `resolvePadVertexRightAngle` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_STRUCT_ANALYSIS]` | static ArchitectPadGuide? resolvePadVertexRightAngle( |
| `_padNormal` | `ArchitectLandscapeTool` | `[TAG:ARCH_TOOL_STRUCT_ANALYSIS]` | static Offset _padNormal(Offset direction) |

---

## 5. Key State Fields & Controllers Registry (50 fields)

- `points` (`List<Offset>`)
- `closed` (`bool`)
- `suggestedElevation` (`double?`)
- `sourceLayer` (`String?`)
- `anchorPoint` (`Offset?`)
- `terrainState` (`ArchitectTerrainState`)
- `terrainMode` (`ArchitectTerrainDraftMode`)
- `terrainElevation` (`double`)
- `terrainDatumElevation` (`double`)
- `contourInterval` (`double`)
- `contourAbsoluteElevation` (`double`)
- `contourClosed` (`bool`)
- `contourMajor` (`bool`)
- `contourAutoTrace` (`bool`)
- `pickedContourPreview` (`ArchitectPickedContourCandidate?`)
- `pathwayWidth` (`double`)
- `pathwayCurbMode` (`ArchitectPathwayCurbMode`)
- `pathwayCurbWidth` (`double`)
- `pathwayCurbHeight` (`double`)
- `pathwayMaterial` (`ArchitectPavingMaterial`)
- `pathwayClosed` (`bool`)
- `pathwayReferenceLine` (`PathwayReferenceLine`)
- `pathwayChained` (`bool`)
- `plantSpecies` (`ArchitectPlantSpecies`)
- `plantPlacementMode` (`ArchitectVegetationPlacementMode`)
- `plantCrownDiameter` (`double`)
- `plantHeight` (`double`)
- `plantRowSpacing` (`double`)
- `hedgeWidth` (`double`)
- `fencePreset` (`ArchitectSiteFencePreset`)
- `fenceHeight` (`double`)
- `fenceThickness` (`double`)
- `fencePierSpacing` (`double`)
- `fenceSlopeMode` (`ArchitectFenceSlopeMode`)
- `streetRoadWidth` (`double`)
- `streetCurbWidth` (`double`)
- `streetCurbHeight` (`double`)
- `streetHasLeftSidewalk` (`bool`)
- `streetLeftSidewalkWidth` (`double`)
- `streetHasRightSidewalk` (`bool`)
- `streetRightSidewalkWidth` (`double`)
- `streetMarkingStyle` (`ArchitectRoadMarkingStyle`)
- `streetMarkingWidth` (`double`)
- `streetRoadMaterial` (`ArchitectPavingMaterial`)
- `streetSidewalkMaterial` (`ArchitectPavingMaterial`)
- *+5 additional fields in source*
