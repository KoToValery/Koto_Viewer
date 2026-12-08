# Architect Zone Painter Helper — Reference & Navigation Map
> **Path**: `lib/src/features/architect/rendering/architect_zone_painter_helper.dart`  
> **Primary class**: `ArchitectZonePainterHelper`  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/rendering/architect_zone_painter_helper.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_PAINTER_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-ZONE-SCHEDULES]` | — | Grouped Room Schedules |
| `[SEC-02-ZONE-STAMPS]` | — | Zone Contours And Stamps |
| ↳ `[SUB]` | `[TAG:ZONE_STAMP_LAYOUT]` | Room and apartment stamp placement, shared bounds, and separate room-name and area typography |
| `[SEC-03-ZONE-DRAFT]` | — | Contour Drafting And Editing Previews |
| `[SEC-04-ZONE-TABLES]` | — | Room Schedule Table Layout |

`roomStampBounds` and `drawZones` share stamp placement. The workspace uses
the bounds to select the zone, open its context menu, and capture stamp drags.
The renderer uses the saved offset or the live drag position. A missing offset
uses automatic placement. Stamp size follows the drawing's annotation scale
and can extend beyond the zone contour.

`scheduleTables` computes bounds for the saved layouts and the two placement
previews. `baseOrigin` arranges all groups from the placement point.
`previewTableId` and `previewOrigin` reposition a single group. The paper
layout also returns `zoneHitBounds` for apartment titles and room numbers/names.
The workspace uses the same row bounds for picking. `_paperTable` sizes each
column to its widest cell and lays out each room on a single row. Cell padding
and minimum widths use the 1:50 text reference scale in model coordinates.
Apartment headings include the contour area.

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `ArchitectZonePainterHelper` | class | 23 | `class ArchitectZonePainterHelper` |

---

## 4. Method & Action Directory (16 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `drawZoneSchedule` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Draws the room schedule table or ghost preview. |
| `drawZones` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Renders all functional zones for the active storey. |
| `_drawSingleZone` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | static void _drawSingleZone( |
| `roomStampBounds` | `ArchitectZonePainterHelper` | `[TAG:ZONE_STAMP_LAYOUT]` | Model bounds using the same text scope and layout as the painted stamp. |
| `_layoutRoomStamp` | `ArchitectZonePainterHelper` | `[TAG:ZONE_STAMP_LAYOUT]` | static Rect _layoutRoomStamp( |
| `_drawEdgeDimension` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | static void _drawEdgeDimension( Canvas canvas, Offset p1, Offset p2, double |
| `drawActiveZoneDrag` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Renders the rubber-band interactive drag preview when drawing a new zone. |
| `drawMagneticGuides` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Draws magnetic dashed alignment guide lines. |
| `_drawDashedLine` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | static void _drawDashedLine( Canvas canvas, Offset p1, Offset p2, Paint pai |
| `drawPointByPointDrafting` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Renders point-by-point zone drafting session with orthogonal straightening  |
| `_drawSegmentDimensionAndAngle` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | static void _drawSegmentDimensionAndAngle( |
| `drawEdgeExtrudePreview` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Draws live interactive extrusion step preview when dragging edge midpoint. |
| `getZoneTableTotalHeight` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | static double getZoneTableTotalHeight(int zoneCount) |
| `getZoneTableBounds` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Calculates the bounding rectangle of the table in model coordinates (meters |
| `drawZoneScheduleTable` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Renders a publication-ready compact architectural room finish schedule tabl |
| `drawZoneTableGhostPreview` | `ArchitectZonePainterHelper` | `[TAG:ARCH_PAINTER_MAIN]` | Draws a lightweight ghost placement preview following cursor when placing t |

---

## 5. Key State Fields & Controllers Registry (6 fields)

- `zoneTableTotalWidth` (`double`)
- `zoneTableDrawingScale` (`double`) — Fixed conversion from table drafting units to model metres, matching the
- `zoneTableTitleHeight` (`double`)
- `zoneTableHeaderHeight` (`double`)
- `zoneTableRowHeight` (`double`)
- `zoneTableColWidths` (`List<double>`)
