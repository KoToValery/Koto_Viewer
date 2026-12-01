# Architect Landscape Painter Helper — Reference & Navigation Map
> **Path**: `lib/src/features/architect/rendering/architect_landscape_painter_helper.dart`  
> **Primary class**: `ArchitectLandscapePainterHelper` (+1 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/rendering/architect_landscape_painter_helper.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_PAINTER_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-ARCHITEC]` | `[TAG:ARCH_PAINTER_ARCHITEC]` | Declarations: `ArchitectElevationPlantPaths` |
| `[SEC-02-STATE]` | `[TAG:ARCH_PAINTER_STATE]` | `ArchitectLandscapePainterHelper` state fields (1 fields: `ArchitectLandscapePainterHelper._`) |
| `[SEC-03-CORE]` | `[TAG:ARCH_PAINTER_CORE_LOGIC]` | Core Operations & Helpers: `drawTerrain` (1 methods) |
| `[SEC-04-PAINT]` | `[TAG:ARCH_PAINTER_PAINT_RENDER]` | Canvas Painting & Geometry Rendering: `_drawTerrainSurface`, `drawPathways`, `_drawBoundaryGrassTicks` (3 methods) |
| `[SEC-05-CORE]` | `[TAG:ARCH_PAINTER_DRAW_STREETS]` | Core Operations & Helpers: `drawStreets`, `_drawCurbJointTicks`, `_pavingHatchPattern`, `_pavingFillTint` (4 methods) |
| `[SEC-06-PAINT]` | `[TAG:ARCH_PAINTER_DRAW_SINGLE]` | Canvas Painting & Geometry Rendering: `_drawSingleSiteFence`, `_drawRoadMarkings`, `drawSiteFences` (3 methods) |
| `[SEC-07-CORE]` | `[TAG:ARCH_PAINTER_DRAW_PLAN]` | Core Operations & Helpers: `drawPlanVegetationItem`, `drawVegetation` (2 methods) |
| `[SEC-08-PAINT]` | `[TAG:ARCH_PAINTER_ELEVATION_PLANT]` | Canvas Painting & Geometry Rendering: `buildElevationPlantPaths`, `_drawPlanHedge` (2 methods) |
| `[SEC-09-CORE]` | `[TAG:ARCH_PAINTER_DRAW_ACTIVE]` | Core Operations & Helpers: `drawActiveLandscapeDraft`, `drawPickedContourPreview`, `_elevationScallopedCrown`, `_scallopedCirclePath` (5 methods) |
| `[SEC-10-DIMS]` | `[TAG:ARCH_PAINTER_DIMS_ANNOT]` | Dimensions, Text & Annotations: `_drawSmallLabel`, `_starburstPath`, `_drawDashedPath`, `_safePathOp` (5 methods) |
| `[SEC-11-PARSE]` | `[TAG:ARCH_PAINTER_PARSER_IO]` | Parsing, Serialization & Underlays: `drawBuildingSiteUnderlay`, `_drawSiteEntranceMarker`, `_isNearOuterLoops`, `_pointToSegmentDistance` (4 methods) |

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `ArchitectElevationPlantPaths` | class | 4 | `class ArchitectElevationPlantPaths` |
| `ArchitectLandscapePainterHelper` | class | 30 | `class ArchitectLandscapePainterHelper` |

---

## 4. Method & Action Directory (31 methods indexed)

For proposed pads, `drawTerrain` draws the clipped wall crown footprint
from `ArchitectTerrainComposite.retainingWallCopings`. It replaces the dashed
pad edge on retaining spans and shares the same footprint with profiles and 3D.

Published contour strokes use `_terrainContourMask` under
`[TAG:ARCH_PAINTER_CORE_LOGIC]`. It uses the ground perimeter shared with
`drawBuildingSiteUnderlay` and the paving, curb and corner geometry shared
with `drawPathways`. `_drawSmallLabel` places contour elevations clear of
these footprints and neighbouring contour labels in paper orientation.

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `ArchitectElevationPlantPaths` | `ArchitectElevationPlantPaths` | `[TAG:ARCH_PAINTER_ARCHITEC]` | const ArchitectElevationPlantPaths({ required this.canopyFill, required thi |
| `ArchitectLandscapePainterHelper._` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_STATE]` | ArchitectLandscapePainterHelper._() |
| `drawTerrain` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_CORE_LOGIC]` | static void drawTerrain( |
| `_drawTerrainSurface` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_PAINT_RENDER]` | static void _drawTerrainSurface( |
| `_drawBoundaryGrassTicks` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_PAINT_RENDER]` | static void _drawBoundaryGrassTicks( Canvas canvas, List<Offset> polygon, d |
| `drawPathways` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_PAINT_RENDER]` | Fills pathway corners and draws nosings from the fitted stairs. `drawSelectedPathwayHandles` uses the same landing bounds. |
| `_drawCurbJointTicks` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_STREETS]` | static void _drawCurbJointTicks( |
| `_pavingFillTint` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_STREETS]` | static Color _pavingFillTint(ArchitectPavingMaterial material) => switch (m |
| `_pavingHatchPattern` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_STREETS]` | static ArchitectHatchPattern? _pavingHatchPattern( ArchitectPavingMaterial  |
| `drawStreets` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_STREETS]` | static void drawStreets( |
| `_drawRoadMarkings` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_SINGLE]` | static void _drawRoadMarkings( |
| `drawSiteFences` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_SINGLE]` | static void drawSiteFences( |
| `_drawSingleSiteFence` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_SINGLE]` | static void _drawSingleSiteFence( |
| `drawVegetation` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_PLAN]` | static void drawVegetation( |
| `drawPlanVegetationItem` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_PLAN]` | static void drawPlanVegetationItem( |
| `_drawPlanHedge` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_ELEVATION_PLANT]` | static void _drawPlanHedge( |
| `buildElevationPlantPaths` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_ELEVATION_PLANT]` | Generates clean, architectural 2D vector elevation/section paths for a plan |
| `drawActiveLandscapeDraft` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_ACTIVE]` | static void drawActiveLandscapeDraft( |
| `drawPickedContourPreview` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_ACTIVE]` | Draws the live highlight for a CAD underlay contour detected under the lift |
| `_polygonPath` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_ACTIVE]` | static Path _polygonPath(List<Offset> pts, |
| `_scallopedCirclePath` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_ACTIVE]` | static Path _scallopedCirclePath( |
| `_elevationScallopedCrown` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DRAW_ACTIVE]` | static Path _elevationScallopedCrown( |
| `_starburstPath` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DIMS_ANNOT]` | static Path _starburstPath( |
| `_drawDashedPath` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DIMS_ANNOT]` | static void _drawDashedPath( Canvas canvas, Path path, Paint paint, |
| `_drawSmallLabel` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DIMS_ANNOT]` | static void _drawSmallLabel( |
| `_safePathOp` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DIMS_ANNOT]` | static Path _safePathOp(PathOperation op, Path a, Path b) |
| `siteBuildingPerimeter` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_DIMS_ANNOT]` | Draws the ground-contact building exterior perimeter, entrance door markers |
| `drawBuildingSiteUnderlay` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_PARSER_IO]` | static List<List<Offset>> drawBuildingSiteUnderlay( |
| `_drawSiteEntranceMarker` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_PARSER_IO]` | static void _drawSiteEntranceMarker( |
| `_isNearOuterLoops` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_PARSER_IO]` | static bool _isNearOuterLoops( Offset pt, List<List<Offset>> loops, double  |
| `_pointToSegmentDistance` | `ArchitectLandscapePainterHelper` | `[TAG:ARCH_PAINTER_PARSER_IO]` | static double _pointToSegmentDistance(Offset p, Offset a, Offset b) |

---

## 5. Key State Fields & Controllers Registry (3 fields)

- `canopyFill` (`Path`)
- `canopyOutline` (`Path`)
- `trunkAndBranches` (`Path`)
