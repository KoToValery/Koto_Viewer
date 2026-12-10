# Architect Project — Reference & Navigation Map
> **Path**: `lib/src/features/architect/models/architect_project.dart`
> **Primary class**: `ArchitectProject` (+1 more)
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## Site Plan landscape underlay

`ArchitectProject.landscapeUnderlay` stores the optional CAD or raster
reference by ID. `copyWith`, `toJson` and `fromJson` carry the reference
through project history and saved files. `withCadUnderlayRemoved` clears
the reference when it removes the linked CAD. See
`[TAG:SITE_LANDSCAPE_UNDERLAY]` in the workspace screen for movement.

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/models/architect_project.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_PROJECT_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-MODELS]` | `[TAG:ARCH_PROJECT_ARCHITEC]` | Declarations: `ArchitectUnit`, `ArchitectDimensionScale`, `ArchitectStorey`, `ArchitectStructuralScheme` (+1 more) |
| `[SEC-02-STATE]` | `[TAG:ARCH_PROJECT_STATE]` | `ArchitectProject` state fields (50 fields: `id`, `name`, `createdAt`, `updatedAt`, `units`) |
| `[SEC-03-PARSE]` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Parsing, Serialization & Underlays: `withCadUnderlayRemoved`, `withCadUnderlayAdded`, `withCadUnderlayUpdated`, `effectiveCadUnderlayForStorey` (16 methods) |
| `[SEC-04-CORE]` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Core Operations & Helpers: `copyWith`, `addStoreyAbove`, `recalculateStoreyElevations`, `batchAddTypicalStoreys` (11 methods) |
| `[SEC-05-PARSE]` | `[TAG:ARCH_PROJECT_TO_JSON]` | Parsing, Serialization & Underlays: `toJson` (1 methods) |

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `ArchitectUnit` | typedef | 0 | `typedef ArchitectUnit = BimDistanceUnit;` |
| `ArchitectDimensionScale` | enum | 0 | `enum ArchitectDimensionScale` |
| `ArchitectStorey` | class | 43 | `class ArchitectStorey` |
| `ArchitectStructuralScheme` | enum | 0 | `enum ArchitectStructuralScheme` |
| `ArchitectLandscapeUnderlay` | typedef | 0 | `typedef ArchitectLandscapeUnderlay = (` |
| `ArchitectProject` | class | 78 | `class ArchitectProject` |

---

## 4. Method & Action Directory (38 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `groupFor` | `ArchitectStorey` | `[TAG:ARCH_PROJECT_ARCHITEC]` | ArchitectElementGroup? groupFor(String id) |
| `expandGroups` | `ArchitectStorey` | `[TAG:ARCH_PROJECT_ARCHITEC]` | Set<String> expandGroups(Set<String> selection) |
| `ArchitectStorey` | `ArchitectStorey` | `[TAG:ARCH_PROJECT_ARCHITEC]` | const ArchitectStorey({ List<ArchitectElementGroup> groups = const [], requ |
| `copyWith` | `ArchitectStorey` | `[TAG:ARCH_PROJECT_ARCHITEC]` | ArchitectStorey copyWith({ List<ArchitectElementGroup>? groups, String? id, |
| `toJson` | `ArchitectStorey` | `[TAG:ARCH_PROJECT_ARCHITEC]` | Map<String, dynamic> toJson() => |
| `ArchitectStorey.fromJson` | `ArchitectStorey` | `[TAG:ARCH_PROJECT_ARCHITEC]` | factory ArchitectStorey.fromJson( Map<String, dynamic> json, ) |
| `ArchitectProject` | `ArchitectProject` | `[TAG:ARCH_PROJECT_STATE]` | const ArchitectProject({ required this.id, required this.name, required thi |
| `cadUnderlayForStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | ArchitectCadUnderlayConfig? cadUnderlayForStorey(String storeyId) |
| `effectiveCadUnderlayForStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Resolves the active CAD underlay for [storeyId], falling back to the |
| `effectiveCadUnderlayOwnerId` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Storeys owning the DXF document painted for [storeyId] (either [storeyId] |
| `isSharedCadUnderlayForStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | bool isSharedCadUnderlayForStorey(String storeyId) |
| `cadUnderlaysForStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | All CAD underlays attached to [storeyId]: |
| `effectiveCadUnderlaysForStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Resolves all CAD underlays active on [storeyId], including any inherited |
| `cadUnderlayById` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | ArchitectCadUnderlayConfig? cadUnderlayById( String storeyId, String? under |
| `withCadUnderlayAdded` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Adds a CAD underlay to [config.storeyId]: |
| `withCadUnderlayUpdated` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Updates an existing CAD underlay in either [cadUnderlays] or [technicalCadU |
| `withCadUnderlayRemoved` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Removes a CAD underlay by [underlayId] on [storeyId], promoting the next |
| `rasterUnderlaysForStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | List<ArchitectRasterUnderlay> rasterUnderlaysForStorey(String storeyId) |
| `elementLayerId` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | String elementLayerId(String elementId, String defaultLayerId) |
| `isElementVisible` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | bool isElementVisible(String elementId, String defaultLayerId) |
| `isLayerVisible` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | bool isLayerVisible(String layerId) |
| `formatLength` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | String formatLength(double meters) |
| `elevationMarkers3d` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | Project-level annotations stored as model X/Y and project elevation |
| `formatLevel` | `ArchitectProject` | `[TAG:ARCH_PROJECT_PARSER_IO]` | String formatLevel(double metres) |
| `absoluteLevelDatum` | `ArchitectProject` | `formatLevel` | Absolute height of project zero from the terrain datum or geodetic survey |
| `ensureSiteStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Ensures the dedicated system-managed site/terrain plan storey exists. |
| `ensureRoofStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Ensures a dedicated roof plan storey exists on top of all storeys. |
| `syncRoofElevation` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Synchronizes the elevation of the roof storey so it always floats above the |
| `addStoreyAbove` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Appends a new storey above the highest normal storey. |
| `batchAddTypicalStoreys` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Batch adds N consecutive typical storeys above the current top normal store |
| `recalculateStoreyElevations` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Recalculates consecutive floor elevations based on heights, from lowest to  |
| `updateStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Updates a storey, optionally recalculating elevations of all storeys above  |
| `deleteStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | Deletes a storey. Disallows deleting the system site plan or the last norma |
| `updateActiveStorey` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | ArchitectProject updateActiveStorey(ArchitectStorey updated) |
| `copyWithGridAxes` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | ArchitectProject copyWithGridAxes(List<StructuralGridAxis> newAxes) |
| `copyWith` | `ArchitectProject` | `[TAG:ARCH_PROJECT_CORE_LOGIC]` | ArchitectProject copyWith({ String? id, String? name, DateTime? createdAt,  |
| `toJson` | `ArchitectProject` | `[TAG:ARCH_PROJECT_TO_JSON]` | Map<String, dynamic> toJson() => |
| `ArchitectProject.fromJson` | `ArchitectProject` | `[TAG:ARCH_PROJECT_TO_JSON]` | factory ArchitectProject.fromJson( Map<String, dynamic> json, ) |
| `ArchitectProject.starterWithCatalog` | `ArchitectProject` | `[TAG:ARCH_PROJECT_TO_JSON]` | Factory creating an architectural project configured from the starter wizar |
| `ArchitectProject.starter` | `ArchitectProject` | `[TAG:ARCH_PROJECT_TO_JSON]` | Factory creating a quick starter template project. |

---

## 5. Key State Fields & Controllers Registry (83 fields)

- `_groups` (`List<ArchitectElementGroup>`)
- `groupableIds` (`Set<String>`)
- `groups` (`List<ArchitectElementGroup>`)
- `id` (`String`)
- `name` (`String`)
- `elevation` (`double`)
- `height` (`double`)
- `cutPlaneHeight` (`double`)
- `floorFinishThickness` (`double`)
- `walls` (`List<ArchitectWall>`)
- `_zones` (`List<ArchitectZone>`)
- `zones` (`List<ArchitectZone>`)
- `columns` (`List<ArchitectColumn>`)
- `beams` (`List<ArchitectBeam>`)
- `slabs` (`List<ArchitectSlab>`)
- `ceilings` (`List<ArchitectSuspendedCeiling>`)
- `roofs` (`List<ArchitectRoofPlane>`)
- `openings` (`List<ArchitectOpening>`)
- `stairs` (`List<ArchitectStair>`)
- `dimensions` (`List<ArchitectDimension>`)
- `elevationMarkers` (`List<ArchitectElevationMarker>`)
- `annotations` (`List<ArchitectAnnotation>`)
- `cadPrimitives` (`List<ArchitectCadPrimitive>`)
- `components` (`List<ArchitectComponentInstance>`)
- `floorDrains` (`List<ArchitectFloorDrain>`)
- `decorativeElements` (`List<ArchitectDecorativeElement>`)
- `pathways` (`List<ArchitectPathway>`)
- `vegetation` (`List<ArchitectVegetationItem>`)
- `siteFences` (`List<ArchitectSiteFence>`)
- `streets` (`List<ArchitectStreet>`)
- `isBuildingStorey` (`bool`)
- `storeys` (`List<ArchitectStorey>`)
- `activeStoreyId` (`String`)
- `layers` (`List<ArchitectLayer>`)
- `elementLayers` (`Map<String, String>`)
- `excludedInheritedCadStoreys` (`Set<String>`)
- `effectiveLayers` (`List<ArchitectLayer>`)
- `activeStorey` (`ArchitectStorey`)
- `roofStorey` (`ArchitectStorey?`) — The dedicated roof lines plan storey, if present.
- `siteStorey` (`ArchitectStorey?`) — The dedicated system-managed terrain / site plan storey, if present.
- `landscapeTargetStorey` (`ArchitectStorey`) — Target storey for landscape mutations (prefers dedicated site plan).
- `groundBuildingStorey` (`ArchitectStorey?`) — Ground-contact building storey used for site footprint & entrance markers.
- `highestWallStorey` (`ArchitectStorey?`) — The highest non-roof, non-site building storey with walls.
- `orderedPlanStoreys` (`List<ArchitectStorey>`) — Storeys ordered for the plan menu / tabs:
- `_emptyStorey` (`var`)
- *+38 additional fields in source*
