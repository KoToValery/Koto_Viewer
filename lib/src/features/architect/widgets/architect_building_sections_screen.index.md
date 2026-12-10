# Architect Building Sections Screen — Reference & Navigation Map
> **Path**: `lib/src/features/architect/widgets/architect_building_sections_screen.dart`  
> **Primary class**: `_BuildingSectionsState` (+4 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/widgets/architect_building_sections_screen.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_SECS_IMPORTS]` | Package, model, service, and widget imports |
| ↳ `[SUB]` | `[TAG:SECTION_DETAIL_TYPOGRAPHY]` | Measured section detail text |
| ↳ `[SUB]` | `[TAG:SECTION_PLOT_STYLE]` | Shared section viewport and plot styling, including projection stroke clipping at ridge ends |

`ArchitectBuildingSectionPainter.paint` uses the caller's text scope for
publication and the workspace viewport, and resolves the selected section's
scope when opened directly. `_detailLayout` uses the same profile to measure
callout text and its bounds.

`planPreview` enables ridge snap and the dashed marker preview in
`ArchitectViewPlan` while a section is being placed.
`planTap` assigns a marker to each new section and saves the localized full
title. The plan painter uses the marker at both arrows.

The standalone section viewer passes its cut wall-layer paths to
`ArchitectProjectionEditor` for profile movement snaps.

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `ArchitectBuildingSectionsScreen` | class | 6 | `class ArchitectBuildingSectionsScreen extends StatefulWidget` |
| `_BuildingSectionsState` | class | 33 | `class _BuildingSectionsState extends State<ArchitectBuildingSectionsScreen>` |
| `_DetailLayout` | class | 7 | `class _DetailLayout` |
| `ArchitectSectionDrawing` | class | 12 | `class ArchitectSectionDrawing` |
| `ArchitectBuildingSectionPainter` | class | 7 | `class ArchitectBuildingSectionPainter extends CustomPainter` |

---

## 4. Method & Action Directory (28 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `ArchitectBuildingSectionsScreen` | `ArchitectBuildingSectionsScreen` | `[TAG:ARCH_SECS_MAIN]` | const ArchitectBuildingSectionsScreen({ super.key, required this.controller |
| `createState` | `ArchitectBuildingSectionsScreen` | `[TAG:ARCH_SECS_MAIN]` | State<ArchitectBuildingSectionsScreen> createState() |
| `initState` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void initState() |
| `changed` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void changed() |
| `dispose` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void dispose() |
| `update` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void update(ArchitectSection value) |
| `geometry` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | ArchitectBuildingSection? geometry(ArchitectSection value) |
| `resetModes` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void resetModes() |
| `_updateRoof` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void _updateRoof( String roofId, ArchitectRoofPlane Function(ArchitectStore |
| `_snapRoofToWalls` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void _snapRoofToWalls(String roofId) |
| `_flipRoofSlope` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void _flipRoofSlope(String roofId) |
| `_deleteRoof` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void _deleteRoof(String roofId) |
| `_openRoofProperties` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | Future<void> _openRoofProperties(String roofId) async |
| `_showRoofContextMenu` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | Future<void> _showRoofContextMenu( Offset globalPosition, String roofId, )  |
| `historyAction` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void historyAction( |
| `planTap` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void planTap(Offset point) |
| `sectionTap` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | void sectionTap(Offset point, double scale, ArchitectSectionDrawing drawing |
| `rename` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | Future<void> rename() async |
| `planPreview` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | Widget planPreview() |
| `changeDepth` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | Future<void> changeDepth() async |
| `build` | `_BuildingSectionsState` | `[TAG:ARCH_SECS_MAIN]` | Widget build(BuildContext context) |
| `_DetailLayout` | `_DetailLayout` | `[TAG:ARCH_SECS_MAIN]` | const _DetailLayout( this.anchor, this.text, this.rows, this.bounds, this.l |
| `ArchitectSectionDrawing` | `ArchitectSectionDrawing` | `[TAG:ARCH_SECS_MAIN]` | ArchitectSectionDrawing( this.project, this.cut, ArchitectBuildingSection d |
| `_detailLayout` | `ArchitectSectionDrawing` | `[TAG:SECTION_DETAIL_TYPOGRAPHY]` | _DetailLayout _detailLayout(ArchitectSlabDetail detail) |
| `ArchitectBuildingSectionPainter` | `ArchitectBuildingSectionPainter` | `[TAG:SECTION_PLOT_STYLE]` | ArchitectBuildingSectionPainter(this.drawing, this.centre, this.scale) |
| `paint` | `ArchitectBuildingSectionPainter` | `[TAG:SECTION_PLOT_STYLE]` | void paint(Canvas canvas, Size size) |
| `_paint` | `ArchitectBuildingSectionPainter` | `[TAG:SECTION_PLOT_STYLE]` | void _paint(Canvas canvas, Size size, ArchitectTextScope scope) |
| `shouldRepaint` | `ArchitectBuildingSectionPainter` | `[TAG:SECTION_PLOT_STYLE]` | bool shouldRepaint(covariant ArchitectBuildingSectionPainter oldDelegate) |

---

## 5. Key State Fields & Controllers Registry (37 fields)

- `controller` (`ArchitectCommandController`)
- `initialSelectedId` (`String?`)
- `onViewSelected` (`ValueChanged<String?>?`)
- `onDraftRequested` (`ValueChanged<ArchitectTool>?`)
- `_sectionId` (`String?`)
- `sectionId` (`String?`)
- `sectionId` (`void`)
- `selectedDetail` (`String?`)
- `selectedRoofId` (`String?`)
- `movingRoofVertically` (`bool`)
- `_roofDragStartLocalY` (`double?`)
- `_roofDragInitialOffset` (`double?`)
- `secondPoint` (`Offset? firstPoint,`)
- `editingCut` (`bool`)
- `transform` (`var`)
- `project` (`ArchitectProject`)
- `cut` (`ArchitectSection?`)
- `_geometryLoader` (`var`)
- `text` (`Offset anchor,`)
- `rows` (`List<String>`)
- `bounds` (`Rect`)
- `lost` (`bool`)
- `number` (`int?`)
- `bottom` (`double rowHeight, textHeight,`)
- `project` (`ArchitectProject`)
- `cut` (`ArchitectSection`)
- `data` (`ArchitectBuildingSection`)
- `l` (`AppLocalizations`)
- `colors` (`ColorScheme`)
- `selected` (`String?`)
- `fontFamily` (`String?`)
- `selectedRoofId` (`String?`)
- `selectedCeilingId` (`String?`)
- `bounds` (`Rect`)
- `drawing` (`ArchitectSectionDrawing`)
- `centre` (`Offset`)
- `scale` (`double`)
