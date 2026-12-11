# DXF Painter — Reference & Navigation Map
> **Path**: `lib/src/features/dxf_viewer/rendering/dxf_painter.dart`
> **Primary class**: `DxfPainter`
> **Important**: Header TOC tags in this file are topic labels. Treat this map as a discovery aid and search concrete class or method names with `rg -n`.

## 1. How to use this map

1. Use this map to identify the painter theme, stats, or rendering method you need.
2. Search the current Dart source, for example: `rg -n "_renderEntity|_renderInsert|_renderDimensionText" lib/src/features/dxf_viewer/rendering/dxf_painter.dart`.
3. Check callers in `dxf_viewer_screen.dart` and `structural_designer_screen.dart` before altering overrides or theme contrast behavior.

## 2. Key declarations & rendering methods

| Area | Concrete symbols | Responsibility |
| --- | --- | --- |
| Themes & diagnostics | `DxfCanvasTheme`, `DxfPaintStats`, `DxfBlockDiagEntry`, `DxfCachedTextLayout` | Canvas theme presets, paint diagnostics, and text layout cache |
| Painter core | `DxfPainter`, `_drawGrid`, `_renderEntity` | Main `CustomPainter` pipeline, culling, grid, and entity dispatch |
| Specialized renderers | `_renderSinglePatternLineFamily`, `_renderInsert`, `_renderDimensionText`, `_drawSingleLeaderAnnotation`, `_drawBadge` | Hatch patterns, block inserts, dimensions, leaders, and measurement badges |

`[TAG:VIEWPORT_PICTURES]` replays a cached scene-space `Picture` when its
buffered CAD region covers the new viewport at the same scale band. The
Viewer supplies the cache and layer revision. Architectural underlays use
`cacheWholeDrawing` for small static drawings and regional recording for
larger drawings and hatches. `_paintOverlays` also supports the Viewer overlay
boundary.
The cache retains a full Model fit-to-screen picture within the existing cache
budget. It can prepare one bounded raster image for motion in dense Model views.
Both belong to the same content key and are discarded when that content changes.

`[TAG:BLOCK_SCENE_PATHS]` retains compiled Model-space block paths after their
complete affine placement. `DxfViewportBlockPaths` belongs to the picture
cache and survives individual scale bands. `_renderInsert` continues to resolve
layer visibility, color and stroke width at each vector recording. Ordered
blocks with wipeouts use the existing ordered entity path.

`[TAG:PAINTER_TEXT_SCALE]` checks the selected text style before consulting the
drawing-origin heuristics. Eligible styles share one origin result per paint.

`[TAG:MODEL_PLACEMENT]` embeds `DxfModelPlacement` in the architectural plan,
drag ghost and import preview. The caller supplies the CAD-to-canvas mapping,
the viewport's CAD bounds and layer overrides. Embedded wipeouts clear an
isolated underlay layer so they affect only earlier geometry in that underlay.

`[TAG:HATCH_VIEWPORT_WORK]` maps the buffered CAD viewport into scene coordinates
once per paint. `_renderHatchPatternLines` intersects the hatch's scene bounds
with that rectangle before enumerating pattern lines and dash cycles. The
original boundary clip, pattern origin and phase remain intact; block mappers
and paper viewports use the same scene coordinates. Callers without
`visibleCadRect` still generate the complete pattern for export/printing.
`_renderHatch` passes the bounds it already clipped into pattern generation.
`_renderSinglePatternLineFamily` batches dash/line contours into one stroke per
family. Raster parity, holes, transformed blocks, paper views and bounded
recording work are covered by `test/dxf_hatch_viewport_test.dart`.
`[TAG:HATCH_OVERVIEW_VISIBILITY]` skips ordinary patterned hatches before path
recording when the Model Viewer sets `hideOverviewHatches` and renders near fit.
The same rule applies inside blocks. Solid and explicit translucent fills and
wipeout masks still draw. Detail zoom and paper or export callers retain their
existing hatch policy.
`[TAG:HATCH_INTERACTIVE_BUDGET]` preflights line families and dash cycles per
hatch and per paint. `DxfViewerScreen` opts in through `interactiveHatches`.
Expensive patterns use a light fill on their original even-odd boundary.
Exact rendering callers retain the existing detail policy. Integer cycle
iteration and batched dots also apply to the detailed path.
Pattern strokes are limited in screen units so high zoom does not merge the
lines into a solid fill.
An over-budget estimate can be refined against a small hatch boundary, which
keeps detail on diagonal strips whose axis-aligned bounds contain many empty rows.
Pan hysteresis uses `_paintedVisibleCadRect` to accumulate movement from the
last recorded layer, including when several small pans skip repainting.

`DxfHatch.isWipeout` renders an opaque canvas-background polygon with no hatch
opacity or boundary stroke. Drawings with masks retain source entity order after
spatial queries, disable geometry/text reordering, and use `orderedCompiled`
blocks. Paper sheets and model-space viewports retain their own background.
`test/dwg_wipeout_test.dart` checks occlusion, front/back geometry, themes and
explicit persistence. Source DWGs still open without persistence/conversion.
