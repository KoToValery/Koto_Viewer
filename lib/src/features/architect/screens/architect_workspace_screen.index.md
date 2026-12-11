# Architect Workspace Screen — Reference & Navigation Map
> **Path**: lib/src/features/architect/screens/architect_workspace_screen.dart
> **Primary class**: _ArchitectWorkspaceScreenState
> **Important**: The source header TOC lists grep tags without line offsets. Treat this map as a discovery aid; verify method names and behavior in the current source with rg.

## 1. How to use this map

### Main tool controls

`[TAG:BUILD_LAYOUT]` places the category rail beside the viewport and gives the
bottom palette the full workspace width. `_workspaceNavigationBar` opens the
localized tool browser. The palette owns category state and sends tool changes
through `_selectPaletteTool` and `_changeTool`. `[TAG:ROOF_TOOL_VIEW]` opens
Roof Lines through `_selectWorkspaceView` before activating the Roof tool.
The existing add-view command creates a missing roof storey and saves it.
During drag and freeform stair placement the controls
hide while the left space keeps the viewport input origin stable.

### Dimension placement

`[TAG:DIMENSION_PLACEMENT]` marks `_isPositioningDimension`. The viewport
routes the primary pointer to `_updatePointerPreview` and commits the offset on
release through `_handleDimensionChainTap`. Two-finger and mouse navigation
stay in `BimEditingViewport`. Placed dimensions use the normal element move
command and retain their facade side through `ArchitectDimensionEditingAdapter`.

### Layout typography

`_previewTypography` receives draft paper sizes from the workspace settings and
print preview dialogs. `_withTypography` applies the draft to rendering only.
The plan painter, projection text scope and publication preview use that same
profile. The dialogs clear the draft on close, and Save commits the shared
document profile used by both the workspace and sheets.
The workspace resolves the paper-to-model conversion with `_annotationScale`
and `ArchitectDocument.annotationScaleFor`. The workspace uses the chosen view
scale or the project default. Layout publishes each placement at its own
scale. `_openSheets` routes ceiling sources
back to the ceiling workspace through their `ceiling:` source key.
Section detail bounds and row spacing use the same type size as the text
painter in `ArchitectSectionDrawing._detailLayout`
(`[TAG:SECTION_DETAIL_TYPOGRAPHY]`).

### Freeform stair reference

New placement follows the wall drafting archetype: `ArchitectStairPerimeterDraft`
traces outside-edge flight/landing segments and `ArchitectStairPerimeterOverlay`
embeds `ArchitectWallDraftingPanel` with the shared numeric keypad. A picked
endpoint opens review and enables exact length entry. Next accepts the segment,
X discards it, and the single Apply check publishes a complete stair once the
riser and layout checks pass. Picking a new endpoint resets the keypad. The existing
`StructuralPointerPainter` renders the lifted pointer; `_freeStairPoint` uses
anchored `_snapElement` and midpoint tracking with a stable unpublished stair
as an additional snap source. Pan/pinch restore provisional aiming through
`beginPointer`/`cancelPointer`. Existing layout editing retains its separate
controller. Regression: `architect_stair_perimeter_test.dart` and both phone locales.

Selected stair handles in `ArchitectStairHandles` include lateral flight moves;
these retain riser counts and reconnect adjacent landing ports. Quick riser edits
use `ArchitectStairRules.applyTargetRiser` and the normal stair command/history path.

`[TAG:STAIR_FREEFORM]`: `_startFreeStair` owns an unpublished
`ArchitectStairDraftController`; `_applyFreeStair` normalizes its placement frame
and publishes one `PutArchitectStair`. `_closeFreeStair` restores the original
display on cancellation, tool/view changes or a changed source document.
Pointer dispatch precedes underlay/selection hit testing. The shared viewport
retains pan/pinch; only active mouse aiming or a precision hold owns the pointer.
Selection/context hold callbacks and the palette are suppressed during the
session. `_freeStairProperties` stages global settings without model history.
`ArchitectStairDraftOverlay` owns compact controls and part/contour grips; the
slab contour workflow and the existing stair property preview are the references.
Existing straight-flight presets enter through the properties dialog's shape
editor. Tests: `architect_stair_custom_test.dart` and
`architect_stair_custom_phone_test.dart`.

1. Use this map to discover a likely analogous feature and its source tags.
2. Search the current Dart source, for example: rg -n "\[TAG:WALL_DRAFT\]|_finishChainedWall" lib/src/features/architect/screens/architect_workspace_screen.dart
3. For behavior changes, read the relevant method bodies and immediate callers/callees. Follow related widgets, services, rendering, and viewport routing only where they participate in the feature.
4. Treat the patterns below as examples. Select the closest behaviorally similar feature; do not copy a pattern mechanically when the new requirement differs.

## 2. Source section registry

`[TAG:SECTION_RIDGE_SNAP]` routes section picks through
`ArchitectViewPlacement.snapRidge` before ordinary element snapping. The first
pick adheres to a roof ridge and the second can follow its extension. Existing
section endpoint grips use the same snap.
Whole-section moves use `ArchitectViewPlacement.snapSectionTranslation` for
parallel, overlapping ridges. `_snapWallMoveDelta` applies it to direct
dragging and `ArchitectDragController.updateTargetHover` to two-point moves.
`_commitViewDirection` gives new sections a persistent marker and localized
title. The plan-marker painter uses the same marker beside both arrows.

| Source anchor | Responsibility |
| --- | --- |
| [SEC-01-WIDGET] | Screen API and widget declaration |
| [TAG:STATE_FIELDS] | Tool flags, drafting state, caches, and preview state |
| [TAG:UNDERLAY_TOOLS] | CAD/raster underlay handlers and related state |
| [TAG:UNDERLAY_CROP] | Selected CAD/raster clipping grips, isolated preview and one-release commit |
| [TAG:UNDERLAY_MASK_EDITOR] | Shared mask input for drawing masks, CAD/raster crops and interior raster exclusions |
| [TAG:SITE_LANDSCAPE_UNDERLAY] | Translate the Site Plan landscape when its linked CAD or raster underlay moves |
| [TAG:CAD_UNDERLAY_IMPORT] | Choose an underlay file, review CAD units or choose a PDF page, then publish |
| [TAG:UNDERLAY_DRAG] | Underlay snap and repositioning |
| [TAG:DRAG_TOOL] | Two-point drag and element relocation |
| [TAG:PROJECTION_HATCH_MOVE] | Snap a projected hatch's translation to visible contours |
| [TAG:NORTH_SYMBOL_EDIT] | North marker hit testing, context menu, and ordinary move |
| [TAG:CEILING_GRID_ORIGIN] | Armstrong grid origin aiming, snapping, and placement |
| [TAG:STATE_LIFECYCLE] | Initialization, listeners, and disposal |
| [TAG:XFORM_COORDS] | Screen/model transforms, snapping, and hit-test helpers |
| [TAG:TOUCH_DOWN] | Pointer-down dispatch and tool start |
| [TAG:TOUCH_MOVE] | Pointer movement, preview, and snapping |
| [TAG:TOUCH_UP] | Pointer-up dispatch and commits |
| [TAG:OBJECT_PLACEMENT] | Furniture precision hold and service tap/hold preview with the shared Apply/Cancel overlay |
| [TAG:OBJECT_REPLACEMENT] | Catalog replacement retaining object identity and placement on the owning storey |
| [TAG:SERVICE_SELECTION] | Plan and ceiling plan picking for native and projected services, with priority over overlapping room fills and stamps |
| [TAG:OPENING_EXACT_SIZE] | Shared modal width/height or diameter for placement and editing. Selected free openings use the wall clearance overlay for editable, nonzero gaps. |
| [TAG:ZONE_LOGIC] | Zone mutations, area updates, and schedules |
| [TAG:WALL_DRAFT] | Wall drafting and chained wall placement |
| [TAG:WALL_ENDPOINT_ANGLE] | Straight-wall endpoint angle constraint and compact unlock control |
| [TAG:PATHWAY_JOINT_ANGLES] | Pathway joint dimensions and direct angle input |
| [TAG:WALL_OPERATION_AXES] | Fillet/Chamfer core-axis geometry; wall-specific axis dimensions for corner edits and Offset |
| [TAG:ARC_EXACT_PLACEMENT] | Shared wall/line/arc sequence: exact chord, shaping, exact rise, commit |
| [TAG:WALL_SPLIT] | Wall splitting and cut sessions |
| [TAG:FENEST_RADIAL] | Door/window placement and radial context actions |
| [TAG:SELECTION_BAR] | Selection HUD, action bars, and layer dialogs |
| [TAG:FENESTRATION_SELECTION_UPDATES] | Selected opening parameters and `_editPaletteOpeningCasing` |
| [TAG:FLOATING_HUD] | Multi-step overlays and interactive edge curving |
| [TAG:CURVING_EXACT_INPUT] | Existing-element Curve: exact h first, fixed-rise side preview, final Apply/Cancel |
| [TAG:CURVING_FEEDBACK] | One neutral localized rise/snap badge, placed clear of edited geometry |
| [TAG:MIRROR_WORKFLOW] | Mirror axis picking, preview, cancellation and commit |
| [TAG:GRID_AXIS] | Grid axis operations |
| [TAG:BUILD_LAYOUT] | Screen layout, bars, sheets, and view switching |
| [TAG:LOGGER_UI] | Diagnostic logs UI |
| [TAG:CANVAS_2D] | 2D viewport, painter stack, and draft overlays |
| [TAG:CAD_EXPANSION_COMMITS] | CAD primitive commit handlers |
| [TAG:ELLIPSE_DRAFT] | Centre/first semi-axis/second semi-axis drafting and exact review |
| [TAG:SHAPE_EXACT_INPUT] | Shared size panel bounded to the available canvas above the palette |
| [TAG:SLAB_DRAFT_CONTROLS] | Manual slab toolbar and staged composition defaults |
| [TAG:POLYGON_ANGLE_LOCK] | Selected Hatch/slab icon-only angle constraint |
| [TAG:VIEW_3D] | 3D viewport and publication preview |
| [TAG:VIEW_3D_SELECTION] | Opens the existing property editor for the picked BIM element on its owning storey. `Architect3dViewport` uses the shared `ArchitectRadialMenu` for Info, and `Cad3DViewport` uses the BIM offset pointer for precision picking on phones. `build3dOpeningSettings` also shows the 2D palette settings for picked doors and windows. |
| [TAG:VIEW_3D_LEVELS] | `_place3dLevel` commits a level mark at the snapped 3D coordinates with model history and autosave. The viewport owns the two-point distance tool and delegates edge snapping and the offset pointer to `Cad3DViewport`. |

## 3. Tool archetypes and reference flows

These are existing reference patterns, not mandatory templates. For a new feature, choose the closest match by interaction and user intent, then verify the implementation in source.

| Interaction archetype | Reference examples to inspect | What to trace |
| --- | --- | --- |
| Drafting and placement with live preview | Wall chain: [TAG:TOUCH_DOWN], [TAG:TOUCH_MOVE], [TAG:TOUCH_UP], [TAG:WALL_DRAFT], [TAG:CANVAS_2D]; _onPointerDown, _onPointerMove, _onPointerUp, _placeDraftSegment, _finishChainedWall | Tool activation/configuration, viewport input, snapping, preview, finish/cancel behavior, commit and undo/persistence |
| Opening placement and editing | [TAG:OPENING_EXACT_SIZE], [TAG:FENEST_RADIAL], [TAG:FENESTRATION_SELECTION_UPDATES]; _placeOpeningWithDimensions, _showOpeningDimensions, _editFreeOpeningClearance | Free openings use exact modal placement and editing. New building-storey openings belong to its ceiling, with geometry resolved by `ArchitectSlabGeometry.openingsFor`. Clearance edits move them through `MoveArchitectElement`. Hosted doors and windows use their own placement preview and `_updateOpeningSettings`. |
| Selected-element context actions | [TAG:SELECTION_BAR], [TAG:FENEST_RADIAL], [TAG:GRID_AXIS]; _handleSelectionTap, _buildSelectionBar | Selection hit path, contextual actions, property controls, cancellation/closing, state updates |
| Decorative profiles | _decorativeToolsEnabled, _nativeProjectionEditor, _openDecorativeStudio, [TAG:VIEW_3D_SELECTION] | `ArchitectDecorativeDraftingOverlay` uses plan-style touch lift, projected contour and layer snaps, and the shared dimension dialogs. It creates freeform profiles, rectangles, circles and guide-based strips through `CreateArchitectDecorativeElement`, then hands the selected ID to `ArchitectProjectionEditor`. Studio shares the drafting geometry and applies edits on the model's owning storey. |
| Drawing masks in projected views | _drawingMaskAt, _nativeProjectionEditor, _commitMaskDraft | Give visible drawing masks priority over projected solids, then pass selection, contour handles and menu actions to the regular CAD editor. The view drawing owns the mask and its undo history. |
| Overlapping selections | _selectAt, _chooseTouchCandidate, _confirmTouchCandidate, _applyTouchCandidate | Arrows preview the current outline. Single confirmation applies the displayed element before opening the selection bar. Multi-select applies the configured operation to the displayed candidate. |
| Plan selection actions | _buildSelectionBar, [TAG:FENESTRATION_SELECTION_FLIP], [TAG:BUILD_LAYOUT] | The mobile overflow includes wall attach and detach. Opening flips use the shared geometry preview and confirm as one history entry. Free Move hides the phone plan toolbar while preserving its space and the canvas size. |
| 2D snapping in projected views | _projectionSnapGeometry, _snapElement, _snapDimensionPoint, _snapWall | Merge the visible projection paths with the active view's drawing entities through `ArchitectSnapGeometry.forProjection`. Convert projection heights to drawing coordinates, account for drawing masks, and reuse the Snap setting. |
| Projected levels | [TAG:PROJECTION_LEVEL], _projectionLevelLabelPosition, _tryStartProjectionLevelDrag, _previewProjectionLevelDrag | Placement picks the elevation and its label position. Move arms the same grip drag used by a selected mark. Dragging previews both axes and saves on release. The witness retains its horizontal station and snaps with the label using visible projection edges. The explicit two-point Drag retains vertical numeric adjustment. |
| Projected wall and roof movement | _nativeProjectionEditor, _showSectionRoofContextMenu | The shared projection editor owns the armed grip, preview, and confirmation. The fallback roof menu opens exact vertical displacement. |
| Projected hatch translation | [TAG:PROJECTION_HATCH_MOVE], _snapProjectionHatchMove, _snapMovingElements, _updateDragTarget | Vertical hatch movement snaps its frozen contour to projected opening, structural and roof contours in either translation path. |
| Multileader placement | _handleTap, _updatePointerPreview, _promptAddLeaderAnnotation | The first tap shows the interaction painter's pale cue. Aiming updates its end before the second tap opens the annotation dialog. |
| Plan levels | [TAG:PLAN_LEVEL], _planLevelElevation, _planLevelPreview | Preview and placement sample finished-floor height at the snapped point through `ArchitectPlanLevel`. The marker commit stores the sampled height. `ArchitectElementsPainterHelper._levelMarkerLayout` resolves the current height for drawing and picking. |
| Selected roof direction | [TAG:ROOF_DIRECTION_ACTIONS]; _buildRadialMenuItems, ArchitectRoofBar | Existing edge-cycle and flip commands update the roof plane through UpdateArchitectRoofPlane; the bar and automatic plan arrow read drainageDirection. |
| Terrain center free-move & 2-point drag | [TAG:TERRAIN_DIRECT_DRAG], [TAG:DRAG_TOOL]; _tryStartTerrainDirectDrag, _updateTerrainDirectDrag, _finishTerrainDirectDrag, _startDragSession, ArchitectTerrainMoveOverlay | Selected non-hole terrain boundaries show a shared center 4-arrow move badge matching underlays; dragging it (or using 2-point Drag) translates the boundary together with linked contours, spots, pads, and holes via one command commit while locking viewport pan. |
| Two-point drag of elements or underlays | [TAG:DRAG_TOOL], [TAG:UNDERLAY_DRAG], [TAG:TOUCH_DOWN], [TAG:TOUCH_MOVE], [TAG:TOUCH_UP]; _startDragSession, _startUnderlaySnapDrag, _updateDragTarget, _cancelDragGesture, _confirmDragPlacement, _cancelDragPlacement, ArchitectDragController | Dormant touch input allows pan/pinch before either pick; taps or precision holds choose points. Navigation preserves the session and placed target; Apply commits once. Both element and underlay drag use the same controller and lifecycle, with no generic geometry-command preview. |
| North symbol | [TAG:NORTH_SYMBOL_EDIT], [TAG:DRAG_TOOL]; _hitNorthSymbol, _openNorthMenu, _finishNorthMove, _startDragSession | The plan marker opens the shared north properties and scale controls. Move places its anchor at the snapped point. Drag uses the normal base, target, and Apply workflow. |
| Multi-step geometry modification | Wall split: [TAG:WALL_SPLIT]. Chamfer/fillet and edge-curving: [TAG:FLOATING_HUD]; _startChamferFilletSession, _buildChamferFilletFloatingOverlay | Session state, preview/rubber band, pan and gesture arbitration, confirm/cancel controls, model command and history |
| CAD/raster underlay placement or repositioning | [TAG:CAD_UNDERLAY_IMPORT], [TAG:UNDERLAY_DRAG], [TAG:DRAG_TOOL]; _addUnderlay, _loadExternalUnderlayForStorey, _startUnderlaySnapDrag, _confirmDragPlacement | Shared file picker, CAD preview and snapshot, PDF page selection, raster calibration, and shared drag lifecycle |

`_doorPreview`, `_windowPreview` and the placement commits take the
specification mark from `ArchitectFenestrationMarks` using the host wall and
walls across all storeys. The command controller splits conflicting marks on
load and commit, including after a wall thickness change.

### Site plan tools

`[TAG:SITE_PLAN_TOOLS]` connects `_onSiteAction` to the survey and parcel
overlays. `_hasSelectedSiteUnderlay` enables the bottom shortcuts after a pick.
The controls row in `_buildSiteControls` places North and `_addUnderlay`
outside the canvas toolbars. Both overlays reuse `ArchitectTransformPointInput`
for pan, zoom and lifted touch aiming. Survey alignment and manual vertex snaps
query visible finite CAD segments through `_siteUnderlaySegments`.
Automatic parcel tracing uses `_siteUnderlaySides` and
`_traceSiteParcel` to preview an unambiguous closed chain from a picked edge
without changing its CAD vertices. Open or branching geometry still offers
side or manual point picks. The parcel overlay uses the same
`ArchitectDraftActionButton` controls as `_buildDraftCancel` for terrain.
`_commitSiteParcel` uses workspace history and BIM saving. The parcel groups
collinear subdivisions and gently turning runs for setback selection and
clearance labels. Setback inputs send the combined trimmed preview to the model painter.

In `[TAG:CANVAS_2D]`, `ArchitectGhostStoreyPainter` draws the saved parcel
boundary with the ghosted site geometry in the default Ghost storeys mode.
`_showWorkspaceSettings` uses `_changeViewPreference` to save the optional
above-only mode alongside the toolbar visibility toggle. The painter selects
the nearest higher floor, and `_showGhostSite` controls inherited Site Plan
CAD, raster and geodesy on building floors. `ArchitectPlanSetbackPainter` draws
the committed setbacks above the floor model in every non-site plan and ignores
pointer input. The site plan owns parcel selection and setback editing.

`_startSiteCadVisibility` opens an exclusive point overlay with hover, candidate
cycling, staged multi-selection, and a temporary hidden-object view. One
confirmation applies the visibility change to the batch. The active Site Plan
and drawing publisher use the filtered model-space document from
`ArchitectCadEntityVisibility`. The raw revision stays available for restoration.

### CAD underlay display settings

`_openCadEditDialog` uses `_updateCadPresentation` to commit opacity, source
colors and source lineweights through the existing model/history/autosave path.
`ArchitectUnderlayPainter` passes the active config and frame into
`paintArchitectCadUnderlay`; `DxfPainter` draws the source model in that frame.
The display controls resolve color, lineweight and opacity without mutating the CAD
document. Its opacity applies to both uniform tint and original colors. Raster
images retain their existing image-opacity controls; CAD-specific style toggles
are omitted for raster inputs. Underlay masks, hit testing and snap geometry
are unchanged by these display settings.

CAD and raster rotation start in `_startUnderlayRotation` and use the same
`ArchitectRotationOverlay` as walls. Numeric angles rotate around the centre
by default. An edge pick sets the pivot and reference, with horizontal and
vertical alignment available after the second pick. CAD references snap on
the original drawing through `_snapTransformPoint`. `_rotateUnderlay` moves
the crop with the source and previews the result before applying one command.
The saved CAD frame supplies the angle for paint, snapping, drag and publication.
Stored survey data remains available to the terrain tools.

### Storey management and return to drawing

`ArchitectWorkspaceViewBar` switches floor and ceiling via the Plan menu. The
active building storey exposes its ceiling view even before adding a saved
ceiling sub-plan. Both entries use `_selectWorkspaceView`.
Ceilings & MEP treats walls and their hosted doors and windows as references.
`_isWallReference`, `_selectionMembers` and `_marqueeHits` exclude them from
selection while the painter, snaps and measurement still use the full storey.
`ArchitectWorkspaceViewController.allowsEdit` guards previews and commits.

The Armstrong grid origin in `[TAG:CEILING_GRID_ORIGIN]` uses the viewport's
shared touch hold, offset pointer, and `_snapElement` preview/commit. The ceiling
stays selected while aiming. Release updates it through `UpdateArchitectCeiling`.
The shared bottom selection bar holds ceiling height, grid and contour actions.
The top `_ceilingControl` only handles creation. Ceiling contour dimensions
and offsets use `_applyExactPolygonCandidate` to commit from the keypad.

`_manageWorkspaceViews(plan)` opens `ArchitectStoreysScreen` with the shared
model controller. The manager returns its selected storey ID through the route;
the explicit Back/Return controls reopen it through `_selectWorkspaceView`,
preserving the workspace's camera/navigation lifecycle. Storey edits use the
existing command history and the workspace model listener's save debounce.
The manager's copy action opens `ArchitectCopyStoreyDialog` and executes
`CopyArchitectElementsAcrossStoreys`; no separate copy controls or category
state are maintained in the manager.

### Terrain properties

`_showTerrainProperties` exposes the project's optional `landscapeUnderlay`
reference on outer terrain boundaries. The terrain toolbar opens
`_editLandscapeUnderlay` for surveys with only contours, spots or pads.
`_withMovedUnderlaySite` applies the matching underlay's planar delta to the
parcel and `ArchitectSiteLandscape.translate` moves both terrain states,
site survey coordinates and landscape elements. Underlay center drags and
two-point moves use the same path for preview and their single history commit.
The numerical site clearance move translates the linked landscape once
together with the parcel and all site underlays.

Site Plan selection uses `ArchitectLandscapeTool.terrainStateOf`. Properties
and the landscape bar call `_setTerrainState`, which moves the selected terrain
element between surfaces through a single project history entry.

The Landscape catalog exposes `ArchitectTool.terrainPad` beside Pathway.
It starts in Proposed terrain, with a relative elevation control in the
landscape bar. Flat pads use `[TAG:TERRAIN_PAD_SNAPPING]` and `_resolveLandscapeDraftPoint`
for both preview and placement. `ArchitectLandscapeTool.resolvePadDraftGuides`
prioritizes perpendicular and closing guides over object snaps.
Vertex drags use `resolvePadVertexRightAngle` when angles are locked. Drafting
and handle editing exclude modeled terrain contours from object snaps.
`_commitLandscapeProject` selects the new pad
through `_applySelectionId` so it uses the terrain contour editor. The owning
terrain lists linked pad elevations in `_showTerrainProperties`. The same
dialog exposes the selected pad's elevation and proposed edge transition.
Plan and section share `ArchitectPadElevationFields` for absolute and
building-relative elevation. Section uses its ordinary projection editor and
the open pad paths described by `[TAG:SECTION_PAD_PROFILES]`.
For Automatic, the current polygon edge can override its transition in the
same dialog. The pad and override changes share the existing project commit.
`ArchitectTerrainComposite` delegates to `ArchitectAutomaticPadTransitions`
for the terrain footprints used by plan, sections, elevations and 3D.

### Layer visibility menu

Layer visibility menu: `_openLayersDialog` under `[TAG:SELECTION_BAR]` follows
the live-listener pattern of `ArchitectGridAxisBar`. Its route listens to
`_commands` and passes the current project into `ArchitectLayersDialog` on each
change, including Undo/Redo. The existing callbacks commit and save as before.
`ArchitectWorkspaceViewController.commit` forwards layers and element-layer
assignments to the source model from sections/elevations, alongside line styles.
`ArchitectLayer.sortedForDisplay` groups hidden layers first, then sorts each
group by localized name; the element-layer picker shares that display order.
The modal route retains normal input blocking for the drawing viewport.

### Drag entry points and exclusive ownership

| Entry point | Session owner | Confirmation and cancellation |
| --- | --- | --- |
| _handleRadialAction(move), _setSelectionMove(free), _changeTool(drag) | _startDragSession -> ArchitectDragController | _confirmDragPlacement / _cancelDragPlacement |
| CAD/raster context Move | _startUnderlaySnapDrag -> ArchitectDragController | Same Drag handlers, preserving underlay coordinates and masks |
| Transverse move or numeric offset | _beginGeometryCommand(move) and the existing constrained-edit state | Generic geometry-command handlers; do not merge with free Drag |

Free Drag must not coexist with _commandPreview: one owner of preview, cancel,
and commit. A touch down leaves the selected element inactive so an ordinary
swipe pans, including over the selected element or its leader grip. A tap or
precision-hold release picks the base (on or off the element) without moving
anything. A separate pick freezes a valid target candidate (_dragTargetPlaced).
`_updateDragAim` shares the drafting hold/offset-pointer pattern through
`_beginPlacementHold` and `StructuralPointerInteraction.placementTarget`;
grabbing the default leader preserves its offset while relocating the base.
The viewport locks pan only during precision aiming (or direct mouse aiming),
and disables selection/context hold timers. Pinch, scroll and trackpad navigation
interrupt the gesture through _cancelDragGesture while preserving the tool,
base and any already placed target. A later canvas pick may revise the target,
and the sole Drag Apply control publishes one undoable mutation and saves.
While active, drafting/selection/context-hold controls and the bottom palette
are hidden. The palette retains its state and returns after confirm/cancel;
the canvas expands before the base-point pick and stays stable during movement.
Regression coverage: test/features/architect/architect_drag_tool_ui_regression_test.dart.

### Wall operation axes

`[TAG:WALL_OPERATION_AXES]`: `ArchitectWallOperationAxis.core` derives the
calculation line/arc from the physical core. `restore` converts the result back
to the wall's saved placement reference, including concentric arc radii.
`ArchitectChamferFillet.wallPairChamfer` / `wallPairFillet` share this conversion,
keep hosted opening positions, and refuse clipped openings or an impossible
typed radius/setback. Both the second-wall pick and two-wall dialog paths use
the same pure geometry, then the existing atomic commit/Undo/save path.
With one wall or CAD line selected, _startChamferFilletSession starts the
second-element HUD before numeric input. A matching pick selects both elements
and opens _openChamferFilletDialog; a preselected pair opens it immediately.
Dialog cancellation leaves the single-source session available for another pick.
_applyChamferFillet stages the pair through the generic preview, whose sole Apply
publishes the edit. Pending corner picks suppress selection/context hold timers.
`ArchitectOffset` normalizes connected core-axis endpoints, offsets the chains,
and restores each wall's own reference and opening stations. Detached ends stay
independent. CAD/polygon operations retain their native geometry. Short ARB
axis labels are passed only for wall selections; dynamic wall clearances use core faces.
Coverage: `architect_wall_operation_axis_test.dart` and
`architect_wall_core_operations_phone_test.dart`, plus
`architect_corner_selection_test.dart` in `test/features/architect/`.

### Lightweight command controls and hints

ArchitectFloatingCommandOverlay renders independent 32 px action discs with
48 px touch targets on a transparent surface. Labels and the general canvas
guidance use ArchitectCanvasHint (compact, neutral chips); embedded numeric
editors retain their own surface. Drag measurements and snap feedback share
one badge in ArchitectDragPainterHelper to avoid overlapping labels.
These widgets/painters change presentation only; session ownership stays above.

### Mirror axis workflow

`[TAG:MIRROR_WORKFLOW]` covers `_previewMirrorSnap`, `_pickMirrorSnap`,
`_startMirrorSession`, `_executeMirror`, and `_confirmMirror`.
`ArchitectTransformPointInput` owns axis picks and navigation. Aiming applies
`MirrorArchitectElements` to `ArchitectCommandPreview.original`; it never stages
another reflection of the preview. Axis placement stages one candidate and
keeps the Mirror HUD as the sole owner through review. The localized Keep
original checkbox defaults off, reuses a session-stable ID map and rebuilds from
the original model on every toggle. `_confirmMirror` publishes once through the
shared confirmation/history path and selects the final copies. The generic HUD
and generic review input stay suppressed while Mirror owns the session.

### Wall reference, detach and contact-only attach

Wall drafting uses `ArchitectWallAttachment.continuation` to carry the ordered
chain's exterior side through turns. Independent starts retain physical-face
adoption. `_snapWall` selects core-only geometry for walls;
`ArchitectWallGeometry.coreWalls` supplies cached proxies for object snaps,
midpoint tracking, alignment, translation and endpoint edits. Two-point Drag also
uses core geometry for both picks when its selection contains walls. Other drawing tools
keep the full physical geometry. A snapped `corePoint` lets
`_orientWallReference` compensate the active finish-based leading line, including
inside plaster, before preview/commit.

`ArchitectWallDraftControls` places reference, Flip and curve controls above
the exact length without resetting the keypad. The exact panel exposes Axis,
Inside and Outside as separate icon buttons; the toolbar retains its compact
reference dropdown. Flip shares `_flipDraftWallSide`
with the toolbar; `_setDraftWallCurve` / `_toggleExactWallCurve` preserve the current chord and enter
the existing `_beginDraftArcShaping` flow on confirmation. The wall panel uses
`BimDistanceDraftingPanel.continuePrimary`; Enter follows Next when shown.
The arc hint distinguishes picking the end, confirming an already fixed chord,
and setting rise/direction. `_commitWallArc` follows the current chain mode via
`_commitCurrentWallSegment`; the next segment starts at the saved arc endpoint.
Toolbar and palette shape changes retain the chain, and switching back to a
straight segment during shaping restores the fixed chord for exact review.
All labels/tooltips use ARB messages. Placement continues through
`_placeDraftSegment`, `CreateArchitectWall`, command history and the existing save
path. With mouse (`!_touchInput`), clicking an existing wall/endpoint in a drawing
tool starts drafting from the snapped point instead of selecting it, the second
click commits the segment directly (or starts arc shaping when curved), and
`_onViewportSecondaryTap` / `_showDraftContextMenu` replaces floating draft
confirm/cancel discs with a Finish / Cancel menu during active drafts. Regression
coverage: `architect_wall_core_snapping_test.dart` and
`architect_wall_drafting_controls_test.dart` and `architect_arc_exact_placement_test.dart`.

`_setWallReferenceLine` and wall properties use
`SetArchitectElementProperties.preserveWallPosition` (default true). The core
axis remains fixed while the saved reference is reconstructed, including
concentric arcs; connected neighbours are not carried by that representation
change. The setting can be disabled explicitly.

`_triggerWallDetach` commits the selected walls' detached state immediately.
The persisted `ArchitectWall.autoAttachAfterMove` distinguishes a temporary user
Detach from cut ends. Movement commands call `ArchitectWallConnectionPolicy.afterMove`
using the original detached wall, so old neighbours do not follow it. A real
relocation restores connections only at finite physical contact; a free wall
keeps waiting. Zero movement and cancellation do not release Detach. `AttachArchitectWalls` validates existing finite end-cap/body contact and
only changes connection flags. CAD vertex joining retains its separate command.
Contact predicates use model metres (0.1 mm tolerance), never the pointer radius.

### Core clearances and contour editing

`ArchitectWallClearance.nearest`, `endpoints`, and `nearView` use physical core
faces for witnesses and numeric movement. Support recognition retains the saved
physical wall relationship, including endpoints placed on a finish face.
Persistent dimension chains have their independent measurement convention.
Chamfer/Fillet initial input and parameter changes share
`BimDistanceDraftingPanel`, project units/decimals and one final command preview.
The second-wall HUD excludes the generic HUD until a result is ready.
Hatch and slab edit entry initializes angle-preserving movement (`extendCatheti`).
The contextual padlock switches between that constraint and free `move` for the
current element. Explicit `pull` remains a separate extrusion operation and hides
the padlock. Other CAD contours retain their existing three operation choices.

Regression coverage: `architect_wall_safety_refinements_test.dart`,
`architect_wall_core_operations_phone_test.dart`, `architect_mirror_elements_test.dart`,
and `architect_wall_operation_axis_test.dart` in `test/features/architect/`.

## 4. Cross-cutting state and owners

### Straight-wall endpoint angle

`[TAG:WALL_ENDPOINT_ANGLE]`: `_buildWallAngleControl` uses the temporary
white-paper badge pattern with a compact face and a 44 px touch target.
`_buildWallClearanceOverlay` passes the current dimension labels and drawing
geometry to the placement check. The badge avoids them and the endpoint/offset
grips, and hides if no clear position is found. A straight selected wall starts
angle-locked. Tapping the badge sets `_wallAngleUnlockedId`; explicit unlock
removes angular capture for small corrections. The choice is transient and
clears with selection.
Unlocked endpoint nudges use a 1 px touch dead zone; other handles retain 6 px.
The endpoint branch of `_updatePointerPreview` uses `ArchitectWallEndpointSnap`
for actual straight walls only; CAD lines, polylines and curved walls keep their
existing resolver. Locked snaps use true crossings on the original direction,
never an off-axis endpoint. Global magnet toggling does not change the lock.
Preview and release keep `UpdateArchitectWall(carryConnections: true)`,
`_commitActiveHandleDrag`, the existing history/save path and gesture ownership.
Whole-wall Drag, transverse move and numeric offset do not use this constraint.
Regression coverage: `test/features/architect/architect_wall_angle_lock_test.dart`.

- _commands: ArchitectWorkspaceViewController, the screen-level document operations controller.
- _modelCommands: ArchitectCommandController; inspect its callers to determine which mutations use this command path.
- _project: active ArchitectProject.
- _viewport: viewport transform and navigation state; verify the actual pan/gesture owner for the operation.
- _activeTool and _cursorModel: active drafting mode and current model-space pointer.
- _selectedElementIds: current selection.
- _activeWallChain: chained wall drafting state.
- _landscapeTool: terrain, pathway, vegetation, fence, and related landscape interactions. `_pathwayWithStairLandings` shares rendered stair positions with handle hit testing and the drag preview.
- `_buildPathwayAngleOverlay` anchors editable dimensions to the selected pathway's connected endpoints. `_editPathwayJointAngle` holds the selected pathway fixed, uses `ArchitectPathwayAngleEdit` for the connected branch, and commits the endpoint updates and automatic stairs together.
- _dragController: the single two-point drag controller for elements and CAD/raster underlays; verify the active branch before changing preview or commit behavior.

## 5. Reference-first implementation checklist

1. For a behavior or interaction change, identify the closest existing feature with the same interaction pattern and inspect its source. Inspect a second only when needed to resolve ambiguity.
2. Trace the relevant input, hit testing/gesture arbitration, state, preview, contextual UI, commit, undo/redo, and persistence across files. Skip layers that the change does not touch.
3. Reuse the established UI behavior for comparable actions. Do not force all tools into a radial menu or all multi-step operations into one overlay.
4. Check cancellation, confirmation, active-pan behavior, hold timers, and underlying-element selection when relevant to the changed interaction.
5. Follow the analogous feature's actual command and save path. Do not assume every mutation uses _modelCommands.execute or _saveBiMProjectIfAttached.
6. Use ARB localization for new user-facing text and follow the nearest equivalent control's mobile behavior.
7. For a small presentation, localization, copy, or layout-only change, use a targeted comparison rather than tracing the full interaction lifecycle.
8. If requirements justify a meaningful deviation, implement it coherently and explain the reason in the change summary.

### Exact curved placement

`[TAG:ARC_EXACT_PLACEMENT]`: `_curvedDraftTool` shares wall, curved CAD line /
polyline, and CAD arc placement. The second canvas pick locks `_draftEnd` and
opens `BimDistanceDraftingPanel`; its Apply calls `_beginDraftArcShaping`
without committing. The third pick opens `_editWallArcDimension(commitDraft:
true)` in sagitta mode. Cancel restores the draft; Apply calls `_commitWallArc`
through the existing draft command/history and save path. The numeric editor
also remains available from the dimension badge without auto-commit.
`_draftArcExactBulge` preserves a typed value across hover. Sagitta 0 is a
straight wall/line (CAD arcs change primitive type to line). Active curved
placement locks single-pointer panning through the viewport callback; existing
context-hold guards reject active drafts before underlay hit testing. The shared
panel uses a centered bottom position on phones, with bounded scrolling for
short viewports. `ArchitectWallArcDimensionDialog` shares the numeric keypad
and permits zero for sagitta while radius still requires a finite positive value.

### Curving feedback presentation

`_buildCurvingEdgeFloatingOverlay` (`[TAG:CURVING_FEEDBACK]`) supplies model
geometry, compact localized snap labels, and drawing obstacle queries to
`widgets/architect_curving_edge_overlay.dart`. `ArchitectCurvingEdgeOverlay`
owns the neutral guide painter and one `h=… · Midpoint` badge. It reuses
`ArchitectClearanceBadgeLayout` and `ArchitectFloatingCommandOverlay`, avoids
the edited curve, walls, grips and endpoints, and reserves canvas edges for
the existing bars. The painter no longer paints a second label on the wall;
midpoint alignment uses the existing `snapMidpoint` ARB message. Pending
Apply/Cancel still call `_commitCurvingEdgeSession` / `_cancelCurvingEdgeSession`;
input routing, snap calculations, model commands and history stay in the screen.

### Existing-element exact Curve workflow

`_initCurvingEdgeSession` opens `_showCurvingEdgeExactInputDialog` immediately
(`[TAG:CURVING_EXACT_INPUT]`), with sagitta mode and the element's actual
curvature (including 0). Wall validation retains its real host properties;
CAD/contour edges use a thin surrogate. Typing updates only the preview.
Accepting the dialog sets `_curvingEdgeExactBulge` and shows the neutral
Apply/Cancel HUD without committing. Handle dragging selects the side and
preserves the entered rise; snap labels appear only when the exact apex
reaches a target. Release returns to review, without reopening numeric input.
Only the HUD Apply calls `_commitCurvingEdgeSession` through the existing
command/history/save path; Cancel restores the original. Dialog callbacks
check project/element/endpoints before applying asynchronous results.

The curving preview branch precedes adopted drawing-tool previews in
`_updatePointerPreview`. Selection/context holds reject active curving sessions,
so stationary holds and secondary taps cannot steal the grip; viewport pan
locking continues through `_isActivelyDraggingHandle`. Final CAD line/arc edits
use the existing `ArchitectLineEditing` adapter with `UpdateArchitectWall`;
polyline/contour segments use `UpdateArchitectBulges`, preserving existing IDs.

### Compact distance checkpoint and corner command identities

`[TAG:DRAFT_DISTANCE_PANEL]`: `_hasDistanceDraftPanel` is the shared visibility
predicate for the pending wall and CAD line/arc/polyline segment.
Snapping never hides the editable distance or chooses another confirmation flow.
The panel starts collapsed, including arc chord input. Tapping its value opens
the existing in-app keypad immediately. Continue/End/Cancel keep the established
callbacks, command/history and save paths. The first-point floating cancel stays
available before a checkpoint; `_draftCancelRect` returns null while the panel
owns cancellation, including hit-test and obstacle rectangles.

`BimDistanceDraftingPanel` uses a single 44 px action row at phone widths, short
localized captions where space permits, and a two-row fallback in narrow hosts.
Its `extraControls` and input state survive leading-line changes. No native
keyboard is opened. Exact-value dialogs can still request an initially open
keypad explicitly.

Selection menus expose Chamfer/Fillet once: walls and CAD segments retain the
wall-actions entries; other contours use the localized Corners group. Both
entries use canonical command IDs. `BimEditActions.icon` and all direct corner
controls share the dedicated `chamfer` and `fillet` SVG IDs; Curve keeps its own
symbol. Coverage: `architect_compact_drafting_panel_test.dart`,
`architect_arc_exact_placement_test.dart` and `command_icons_test.dart`.

### Shape dimensions, ellipse and selected contours

`[TAG:SHAPE_EXACT_INPUT]` places `BimShapeDimensionPanel` through
`ArchitectExactInputOverlay`: bottom-centred on phones and bounded near the
anchor on desktop. Actions precede the collapsible/scrollable local keypad.
`ArchitectEllipseDraft` owns centre -> first semi-axis -> perpendicular second
semi-axis; review is frozen until exact Apply/Cancel. `ArchitectEllipseGeometry`
defines the persisted centre/radii/rotation contract for all consumers. Existing
visible centres are preserved. Placement publishes one creation command.

`[TAG:SLAB_DRAFT_CONTROLS]` stages slab properties in a temporary model until
manual contour completion; it never creates a placeholder in the real project.
`[TAG:POLYGON_ANGLE_LOCK]` uses the wall badge archetype. Edge release for hatches,
slabs and roof outer contours opens `_editPolygonDisplacement` automatically; vertices retain their
separate precision option. Manual Hatch points are accepted immediately with
snaps and never enter the wall distance checkpoint.

`[TAG:ROOF_EDGE_EXACT_INPUT]` connects roof edge release and editable dimensions
to the same live contour preview and keypad confirmation. The keypad keeps any
staged roof edit as its starting geometry and commits it through the normal
geometry command, history and autosave when confirmed.
Roof contour drags suggest the project's last confirmed displacement in the
new drag direction. `_editPolygonDisplacement` records it in
`ArchitectDocument.roofEdgeOffsetMeters` with the contour commit and uses the
dragged value when the saved distance would make the next contour invalid.

Zone and Apartment selection show the selected outline. The context menu and
the selected apartment toolbar both dispatch Edit through `_handleElementAction`.
Clicks and context gestures on stamps or schedule labels use
`_selectZoneAnnotation` and the standard selection path. Schedule placement
and dragging still use `_tryStartZoneTableDrag`.
It starts contour Edit with `_enterPolygonEditing`, which enables the shared
polygon grips and edge dimensions. For automatic zones, Edit enables a manual
contour in `editPreview`. `_commitActiveHandleDrag` stages valid changes on
release, and `_editPolygonDistance` stages a keypad edit on save. Subsequent
edits use the staged contour because `_commandReviewOnly` leaves zone input
active. Apply publishes all edits at once, and Cancel discards them. See
`architect_zone_modes_test.dart` and `architect_apartment_zones_test.dart`.

`_snapZoneBoundary` is shared by manual drafting and contour grip edits.
`ArchitectApartmentZones.snapApartmentBoundary` gives exterior core mitres,
core faces and interior core axes priority over the finished exterior wall.

`[TAG:ZONE_STAMP_DRAG]` uses the viewport's handle capture for direct drags on
the selected stamp. `ArchitectZonePainterHelper.roomStampBounds` shares layout
with the plan and publication renderer. The interaction layer follows
`_zoneStampPreviewCenter` during the drag. Release commits `stampOffset`
through `_updateZone`, and viewport cancellation discards the preview.

`[TAG:ZONE_TABLE_PLACEMENT]` shares table bounds between pointer hits and
the placement preview. Initial placement and menu-driven Move stage an origin
for one `ArchitectFloatingCommandOverlay`. Confirm records it in history and
Cancel drops the preview. Direct dragging preserves the point grabbed within
the table. Selection uses `ArchitectSelectionActionBar` and
`ArchitectRadialMenu`. A canvas tap outside the saved tables clears the
table selection.

### Project snapshots and editable underlay crops

`_underlayOwnerId` is the attached manifest ID or standalone model ID.
`_addUnderlay` is called by both underlay bars. `_loadExternalUnderlayForStorey`
routes DWG/DXF/KCAD to CAD preview and revision publishing. It routes PDF and
images to `_importRasterUnderlay`, which uses the existing PDF page selector and
stores the selected page as a project-owned raster alongside the source PDF.
CAD Replace and Refresh use the CAD path. `_syncCadRevisionHistory` switches
cached documents when Undo/Redo selects an older revision. A CAD config carries units, orientation and layer
overrides. `BimCoordinateFrame.placing` supplies both drag ghost and commit.
`_restorePersistedUnderlays` prefers saved architectural snapshots over supplied
fallback documents. Architectural opening uses
`BimUnderlayLoadMode.architecturalOriginal`; aligned fallback originals are
captured once into owner-local assets with their effective coordinate frame.
Visibility caches are per storey. External changes require explicit Refresh.

`[TAG:UNDERLAY_CROP]` reuses polygon edge geometry with `extendCatheti`, but owns
a separate preview editor. Grip routing precedes raster/selection input. Only
release commits masks through `_commands.commit`; cancellation/navigation drops
the preview. `ArchitectUnderlayClip` supplies inclusive mask hits and clipped
CAD segments for shared/wall/endpoint snaps. Cropped areas cannot steal selection
or snaps; selected boundary grips remain available for expansion. Raster direct
drag also previews without mutation, translating its mask in the same final edit.

`[TAG:UNDERLAY_MASK_EDITOR]` uses `ArchitectAreaMaskOverlay` for two-corner
rectangles, polygons, and shared polygon grips. CAD and raster exterior crops
commit to `maskPolygon`. Raster interior exclusions use image pixels so
they follow scale, rotation, and translation. The standalone `ArchitectTool.mask`
uses the same point input and creates one `PlaceArchitectCadPrimitive`.

`_startSiteCadVisibility` also handles technical CAD from the underlay context
menu. Its lifted touch target picks whole source entities and commits their
revision-local indices. The active underlay, extra CAD layers, snaps and
publication read the same filtered document. The original source is used for
picking objects to restore.
Regression coverage: `architect_drawing_controls_revision_test.dart`,
`architect_ellipse_geometry_test.dart`, `architect_underlay_mask_snap_test.dart`
and `architect_underlay_snapshot_test.dart`.

`_openSheets` connects successful opt-in Layout exports to the BIM dossier for saved projects. `_openNewProjectWizard` keeps existing dossier data when invoked inside a workspace.
