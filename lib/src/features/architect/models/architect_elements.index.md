# Architect Elements — Reference & Navigation Map
> **Path**: `lib/src/features/architect/models/architect_elements.dart`  
> **Primary class**: `ArchitectCadPrimitive` (+9 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/models/architect_elements.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_ELEMENT_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-MODELS]` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | Declarations: `ArchitectVisualState`, `FenestrationElevationDetail`, `ArchitectCutDisplayMode`, `ArchitectBeam` (+3 more) |
| `[SEC-02-MODELS]` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | Declarations: `ArchitectStair`, `ArchitectDimensionAnchor`, `ArchitectDimensionStyle`, `ArchitectDimension` |
| `[SEC-03-MODELS]` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | Declarations: `ArchitectElevationMarker`, `ArchitectLineEndCap`, `RoofSlopeFormat`, `RoofSlopeDirection` (+3 more) |
| `[SEC-04-ARCHITEC]` | `[TAG:ARCH_ELEMENT_ARCHITEC_4]` | Declarations: `ArchitectCadPrimitive` |

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `ArchitectVisualState` | enum | 0 | `enum ArchitectVisualState` |
| `FenestrationElevationDetail` | enum | 0 | `enum FenestrationElevationDetail` |
| `ArchitectCutDisplayMode` | enum | 0 | `enum ArchitectCutDisplayMode` |
| `ArchitectBeam` | class | 27 | `class ArchitectBeam` |
| `ArchitectSlab` | class | 19 | `class ArchitectSlab` |
| `OpeningType` | enum | 0 | `enum OpeningType` |
| `ArchitectOpening` | class | 9 | `class ArchitectOpening` |
| `ArchitectStair` | class | 22 | `class ArchitectStair` |
| `ArchitectDimensionAnchor` | class | 10 | `class ArchitectDimensionAnchor` |
| `ArchitectDimensionStyle` | enum | 0 | `enum ArchitectDimensionStyle` |
| `ArchitectDimension` | class | 31 | `class ArchitectDimension` |
| `ArchitectElevationMarker` | class | | Level position, symbol, formatting, and optional facade absolute-height preference |
| `ArchitectLineEndCap` | enum | 0 | `enum ArchitectLineEndCap` |
| `RoofSlopeFormat` | enum | 0 | `enum RoofSlopeFormat` |
| `RoofSlopeDirection` | enum | 0 | `enum RoofSlopeDirection` |
| `ArchitectRoofSlopeArrow` | class | 13 | `class ArchitectRoofSlopeArrow` |
| `ArchitectAnnotation` | class | 19 | `class ArchitectAnnotation` |
| `CadPrimitiveType` | enum | 0 | `enum CadPrimitiveType` |
| `ArchitectCadPrimitive` | class | 41 | `class ArchitectCadPrimitive` |

---

## 4. Method & Action Directory (49 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `ArchitectBeam` | `ArchitectBeam` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | const ArchitectBeam({ required this.id, required this.startPoint, required  |
| `isCutAt` | `ArchitectBeam` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | bool isCutAt(double storeyCutPlane) |
| `isOverheadAt` | `ArchitectBeam` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | bool isOverheadAt(double storeyCutPlane) |
| `copyWith` | `ArchitectBeam` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | ArchitectBeam copyWith({ String? id, Offset? startPoint, Offset? endPoint,  |
| `toJson` | `ArchitectBeam` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | Map<String, dynamic> toJson() => |
| `ArchitectBeam.fromJson` | `ArchitectBeam` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | factory ArchitectBeam.fromJson(Map<String, dynamic> json) |
| `containsPoint` | `ArchitectBeam` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | bool containsPoint(Offset pt, |
| `ArchitectSlab` | `ArchitectSlab` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | const ArchitectSlab({ required this.id, this.holes = const [], required thi |
| `copyWith` | `ArchitectSlab` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | ArchitectSlab copyWith({ String? id, List<List<Offset>>? holes, List<Offset |
| `toJson` | `ArchitectSlab` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | Map<String, dynamic> toJson() => |
| `ArchitectSlab.fromJson` | `ArchitectSlab` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | factory ArchitectSlab.fromJson(Map<String, dynamic> json) |
| `containsPoint` | `ArchitectSlab` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | bool containsPoint(Offset pt) |
| `ArchitectOpening` | `ArchitectOpening` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | const ArchitectOpening({ required this.id, required this.boundary, this.lab |
| `copyWith` | `ArchitectOpening` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | ArchitectOpening copyWith({ String? id, List<Offset>? boundary, String? lab |
| `toJson` | `ArchitectOpening` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | Map<String, dynamic> toJson() => |
| `ArchitectOpening.fromJson` | `ArchitectOpening` | `[TAG:ARCH_ELEMENT_ARCHITEC]` | factory ArchitectOpening.fromJson(Map<String, dynamic> json) |
| `ArchitectStair` | `ArchitectStair` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | const ArchitectStair({ required this.id, required this.startPoint, required |
| `ArchitectStair.fromCorner` | `ArchitectStair` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | Placement uses the outer end of the first riser. The stored axis remains |
| `copyWith` | `ArchitectStair` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | ArchitectStair copyWith({ String? id, Offset? startPoint, Offset? endPoint, |
| `toJson` | `ArchitectStair` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | Map<String, dynamic> toJson() => |
| `ArchitectStair.fromJson` | `ArchitectStair` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | factory ArchitectStair.fromJson(Map<String, dynamic> json) |
| `ArchitectDimensionAnchor` | `ArchitectDimensionAnchor` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | const ArchitectDimensionAnchor({ required this.point, this.elementId, this. |
| `at` | `ArchitectDimensionAnchor` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | ArchitectDimensionAnchor at(Offset value) |
| `toJson` | `ArchitectDimensionAnchor` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | Map<String, dynamic> toJson() => |
| `ArchitectDimensionAnchor.fromJson` | `ArchitectDimensionAnchor` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | factory ArchitectDimensionAnchor.fromJson(Map<String, dynamic> json) |
| `ArchitectDimension` | `ArchitectDimension` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | const ArchitectDimension({ required this.id, required this.startPoint, requ |
| `arcPointAt` | `ArchitectDimension` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | Offset arcPointAt(double ratio) |
| `rawOffsetForPoint` | `ArchitectDimension` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | Computes the signed perpendicular (or radial for curved arcs) offset |
| `copyWith` | `ArchitectDimension` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | ArchitectDimension copyWith({ String? id, Offset? startPoint, Offset? endPo |
| `toJson` | `ArchitectDimension` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | Map<String, dynamic> toJson() => |
| `ArchitectDimension.fromJson` | `ArchitectDimension` | `[TAG:ARCH_ELEMENT_ARCHITEC_2]` | factory ArchitectDimension.fromJson(Map<String, dynamic> json) |
| `ArchitectElevationMarker` | `ArchitectElevationMarker` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | const ArchitectElevationMarker({ required this.id, required Offset position |
| `moveInProjection` | `ArchitectElevationMarker` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | Translates the marker and creates or carries the horizontal witness line. |
| `copyWith` | `ArchitectElevationMarker` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | ArchitectElevationMarker copyWith({ String? id, Offset? position, Offset? l |
| `toJson` | `ArchitectElevationMarker` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | Map<String, dynamic> toJson() => |
| `ArchitectElevationMarker.fromJson` | `ArchitectElevationMarker` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | factory ArchitectElevationMarker.fromJson(Map<String, dynamic> json) |
| `ArchitectRoofSlopeArrow` | `ArchitectRoofSlopeArrow` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | const ArchitectRoofSlopeArrow({ required this.id, required this.roofPlaneId |
| `copyWith` | `ArchitectRoofSlopeArrow` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | ArchitectRoofSlopeArrow copyWith({ String? id, String? roofPlaneId, Offset? |
| `toJson` | `ArchitectRoofSlopeArrow` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | Map<String, dynamic> toJson() => |
| `ArchitectRoofSlopeArrow.fromJson` | `ArchitectRoofSlopeArrow` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | factory ArchitectRoofSlopeArrow.fromJson(Map<String, dynamic> json) |
| `ArchitectAnnotation` | `ArchitectAnnotation` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | const ArchitectAnnotation({ required this.id, required this.position, requi |
| `copyWith` | `ArchitectAnnotation` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | ArchitectAnnotation copyWith({ String? id, Offset? position, String? text,  |
| `toJson` | `ArchitectAnnotation` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | Map<String, dynamic> toJson() => |
| `ArchitectAnnotation.fromJson` | `ArchitectAnnotation` | `[TAG:ARCH_ELEMENT_ARCHITEC_3]` | factory ArchitectAnnotation.fromJson(Map<String, dynamic> json) |
| `ArchitectCadPrimitive` | `ArchitectCadPrimitive` | `[TAG:ARCH_ELEMENT_ARCHITEC_4]` | const ArchitectCadPrimitive({ required this.id, this.holes = const [], requ |
| `validatePolyline` | `ArchitectCadPrimitive` | `[TAG:ARCH_ELEMENT_ARCHITEC_4]` | static void validatePolyline(List<Offset> points) |
| `copyWith` | `ArchitectCadPrimitive` | `[TAG:ARCH_ELEMENT_ARCHITEC_4]` | ArchitectCadPrimitive copyWith({ String? id, List<List<Offset>>? holes, Cad |
| `toJson` | `ArchitectCadPrimitive` | `[TAG:ARCH_ELEMENT_ARCHITEC_4]` | Map<String, dynamic> toJson() => |
| `ArchitectCadPrimitive.fromJson` | `ArchitectCadPrimitive` | `[TAG:ARCH_ELEMENT_ARCHITEC_4]` | factory ArchitectCadPrimitive.fromJson(Map<String, dynamic> json) |

---

## 5. Key State Fields & Controllers Registry (157 fields)

- `id` (`String`)
- `startPoint` (`Offset`)
- `endPoint` (`Offset`)
- `width` (`double`)
- `depth` (`double`)
- `baseOffset` (`double`)
- `slopeDegrees` (`double`)
- `cutDisplayMode` (`ArchitectCutDisplayMode`)
- `label` (`String`)
- `slopeRadians` (`double`)
- `elevationRise` (`double`)
- `endBaseOffset` (`double`)
- `verticalDepth` (`double`) — Vertical plumb cut depth preserving perpendicular section thickness [depth].
- `slopedLength` (`double`) — True 3D centerline length along the sloped beam axis.
- `minBottomOffset` (`double`)
- `maxTopOffset` (`double`)
- `length` (`double`)
- `unitVector` (`Offset`)
- `normalVector` (`Offset`)
- `polygonCorners` (`List<Offset>`)
- `holes` (`List<List<Offset>>`)
- `id` (`String`)
- `polygon` (`List<Offset>`)
- `bulges` (`List<double>?`)
- `thickness` (`double`)
- `label` (`String`)
- `assemblyId` (`String?`)
- `coreTopOffset` (`double`) — Concrete reference used by slabs saved before finished-floor anchoring.
- `finishedFloorOffset` (`double?`) — Finished-floor offset from the storey datum at the low edge of a slope.
- `slopeDirection` (`double?`)
- `surfaceTexture` (`ArchitectSurfaceTexture`)
- `tessellatedPolygon` (`List<Offset>`)
- `area` (`double`)
- `centroid` (`Offset`)
- `id` (`String`)
- `boundary` (`List<Offset>`)
- `label` (`String`)
- `type` (`OpeningType`)
- `centroid` (`Offset`)
- `id` (`String`)
- `startPoint` (`Offset`)
- `endPoint` (`Offset`)
- `width` (`double`)
- `_stepCount` (`int`)
- `_hasLanding` (`bool`)
- *+112 additional fields in source*

`ArchitectOpening.inCeiling` preserves the owning storey for selection, copy, and undo. Slab and ceiling geometry resolve which surface the opening cuts.
