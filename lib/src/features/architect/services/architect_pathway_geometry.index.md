# Architect Pathway Geometry — Reference & Navigation Map
> **Path**: `lib/src/features/architect/services/architect_pathway_geometry.dart`  
> **Primary class**: `ArchitectPathwayGeometry` (+7 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/services/architect_pathway_geometry.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_GEOM_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-PATHWAY-MODELS]` | — | Pathway Stations, Steps, And Profiles |
| ↳ `[SUB]` | `[TAG:PATHWAY_PROFILE]` | Approach elevations and stair risers |
| ↳ `[SUB]` | `[TAG:PATHWAY_STAIR_PLACEMENT]` | Automatic flights and stair handles |
| ↳ `[SUB]` | `[TAG:PATHWAY_STAIR_SOLIDS]` | Stair and curb meshes and section paths |
| `[SEC-PATHWAY-JUNCTIONS]` | — | Pathway Junctions And Stair Landings |
| ↳ `[SUB]` | `[TAG:PATHWAY_STAIR_LANDINGS]` | Fit stairs outside end junctions |

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `ArchitectPathwayStation` | class | 10 | `class ArchitectPathwayStation` |
| `ArchitectPathwayStep` | class | 10 | `class ArchitectPathwayStep` |
| `ArchitectPathwayStairFlight` | class | 10 | `class ArchitectPathwayStairFlight` |
| `ArchitectPathwayProfile` | class | 9 | `class ArchitectPathwayProfile` |
| `PathwayStairGroupHandle` | class | 4 | `class PathwayStairGroupHandle` |
| `ArchitectPathwayGeometry` | class | 17 | `class ArchitectPathwayGeometry` |
| `ArchitectPathwayCorner` | class | 5 | `class ArchitectPathwayCorner` |
| `ArchitectPathwayNetwork` | class | 8 | `class ArchitectPathwayNetwork` |

---

## 4. Method & Action Directory (33 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `ArchitectPathwayStation` | `ArchitectPathwayStation` | `[TAG:ARCH_GEOM_MAIN]` | const ArchitectPathwayStation({ required this.s, required this.ratio, requi |
| `withDeck` | `ArchitectPathwayStation` | `[TAG:ARCH_GEOM_MAIN]` | ArchitectPathwayStation withDeck(double nextDeck) |
| `ArchitectPathwayStep` | `ArchitectPathwayStep` | `[TAG:ARCH_GEOM_MAIN]` | const ArchitectPathwayStep({ required this.s0, required this.s1, required t |
| `ArchitectPathwayStairFlight` | `ArchitectPathwayStairFlight` | `[TAG:ARCH_GEOM_MAIN]` | const ArchitectPathwayStairFlight({ required this.group, required this.sSta |
| `ArchitectPathwayProfile` | `ArchitectPathwayProfile` | `[TAG:ARCH_GEOM_MAIN]` | const ArchitectPathwayProfile({ required this.pathway, required this.totalL |
| `deckZAt` | `ArchitectPathwayProfile` | `[TAG:ARCH_GEOM_MAIN]` | Evaluates the transversely-leveled deck elevation at longitudinal station [ |
| `_stepAt` | `ArchitectPathwayProfile` | `[TAG:ARCH_GEOM_MAIN]` | ArchitectPathwayStep? _stepAt(double s) |
| `_stationDeckZAt` | `ArchitectPathwayProfile` | `[TAG:ARCH_GEOM_MAIN]` | double _stationDeckZAt(double s) |
| `lowTerrainZAt` | `ArchitectPathwayProfile` | `[TAG:ARCH_GEOM_MAIN]` | Evaluates the minimum terrain elevation across the pathway width at station |
| `PathwayStairGroupHandle` | `PathwayStairGroupHandle` | `[TAG:ARCH_GEOM_MAIN]` | const PathwayStairGroupHandle({ required this.group, required this.anchor,  |
| `ArchitectPathwayGeometry._` | `ArchitectPathwayGeometry` | `[TAG:ARCH_GEOM_MAIN]` | ArchitectPathwayGeometry._() |
| `resolveProfile` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_PROFILE]` | Resolves the transversely-leveled & stair-stepped 2.5D profile of [pathway] |
| `computeTerrainSlopePercent` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_PROFILE]` | Computes the natural end-to-end terrain slope along [pathway] in percent. |
| `autoGenerateStairGroups` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_PLACEMENT]` | Automatically detects steep slope intervals (`> [maxSlope]`, default 5%) |
| `clampStairGroups` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_PLACEMENT]` | Constrains the requested position and count of each saved flight. |
| `_fitStairGroups` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_PLACEMENT]` | Fits whole treads between the end landings without overlapping flights. |
| `stairGroupHandle` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_PLACEMENT]` | Computes the offset leader-line handle for moving a stair group along [path |
| `buildMesh3D` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | Builds 3D solid triangles for [pathway] with transversely-leveled paving, |
| `buildSectionPaths` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | Draws the paving section with vertical risers at the exact flight stations. |
| `_interpHighTerrain` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | static double _interpHighTerrain( List<ArchitectPathwayStation> stations, d |
| `_paving3DColor` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | static Color _paving3DColor(ArchitectPavingMaterial mat) => switch (mat) |
| `_addPrismSpan` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | static void _addPrismSpan( List<Triangle3D> tris, |
| `_addPolygonPrism` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | static void _addPolygonPrism( List<Triangle3D> tris, List<Offset> poly, |
| `_addClippedPrismSpan` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | Extrudes boolean-clipped paving/curb spans with interpolated top/bottom elevations. |
| `buildNetworkMeshes3D` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | Builds boolean-clean 3D solid triangles for an interconnected pathway network. |
| `buildCornerMeshes3D` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | Builds 3D corner junction triangles for touching/intersecting pathways. |
| `_safeOp` | `ArchitectPathwayGeometry` | `[TAG:PATHWAY_STAIR_SOLIDS]` | static Path _safeOp(PathOperation op, Path a, Path b) |
| `ArchitectPathwayCorner` | `ArchitectPathwayCorner` | `[TAG:ARCH_GEOM_MAIN]` | const ArchitectPathwayCorner({ required this.node, required this.a, require |
| `ArchitectPathwayNetwork._` | `ArchitectPathwayNetwork` | `[TAG:ARCH_GEOM_MAIN]` | ArchitectPathwayNetwork._() |
| `landingBounds` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | Computes start/end longitudinal landing clearances for connected corners. |
| `withStairLandings` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | Positions the rendered stair flights beyond the paving and curb junctions. |
| `resolveCorners` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | static List<ArchitectPathwayCorner> resolveCorners( List<ArchitectPathway>  |
| `_cornerBetween` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | static ArchitectPathwayCorner? _cornerBetween( ArchitectPathway a, Architec |
| `_miteredBandCorner` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | Builds exact mitered paving and outer curb corner geometry for L-bends. |
| `_parallelBridge` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | static ArchitectPathwayCorner? _parallelBridge( ArchitectPathway a, Archite |
| `_curvedCorner` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | static ArchitectPathwayCorner? _curvedCorner( ArchitectPathway a, Architect |
| `_stripCorner` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | static Path? _stripCorner( ArchitectPathway a, double lowA, double highA, A |
| `_distToSegment` | `ArchitectPathwayNetwork` | `[TAG:PATHWAY_STAIR_LANDINGS]` | static double _distToSegment(Offset p, Offset a, Offset b) |

---

## 5. Key State Fields & Controllers Registry (40 fields)

- `s` (`double`)
- `ratio` (`double`)
- `center` (`Offset`)
- `tangent` (`Offset`)
- `normal` (`Offset`)
- `zHighTerrain` (`double`)
- `zLowTerrain` (`double`)
- `zDeck` (`double`)
- `s0` (`double`)
- `s1` (`double`)
- `zBottom` (`double`)
- `zTop` (`double`)
- `zLowTerrain` (`double`)
- `p0Center` (`Offset`)
- `p1Center` (`Offset`)
- `normal0` (`Offset`)
- `normal1` (`Offset`)
- `group` (`ArchitectPathwayStairGroup`)
- `sStart` (`double`)
- `sEnd` (`double`)
- `zStart` (`double`)
- `zEnd` (`double`)
- `riserHeight` (`double`)
- `steps` (`List<ArchitectPathwayStep>`)
- `ascending` (`bool`)
- `sCenter` (`double`)
- `pathway` (`ArchitectPathway`)
- `totalLength` (`double`)
- `stations` (`List<ArchitectPathwayStation>`)
- `flights` (`List<ArchitectPathwayStairFlight>`)
- `group` (`ArchitectPathwayStairGroup`)
- `anchor` (`Offset`)
- `handle` (`Offset`)
- `defaultMaxComfortableSlope` (`double`)
- `defaultTargetRiser` (`double`)
- `defaultTreadDepth` (`double`)
- `node` (`Offset`)
- `a` (`ArchitectPathway`)
- `b` (`ArchitectPathway`)
- `pavingCorner` (`Path`)
