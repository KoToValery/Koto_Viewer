# Architect Projection Editor — Reference & Navigation Map
> **Path**: `lib/src/features/architect/widgets/architect_projection_editor.dart`  
> **Primary class**: `_ProjectionEditorState` (+4 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/widgets/architect_projection_editor.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

The workspace passes `hitDrawingOverlay` and `onPickDrawingOverlay` so
2D levels and masks receive taps, holds and secondary clicks before BIM picking.
The workspace owns selection, handles and menu commands for these annotations.

The decorative quick bar and context menu pass the section or elevation's right
axis to `transformArchitectDecorative`. The command composes a mesh transform
around the solid's centre through the shared edit history. The 3D viewport
uses the local front plane when it calls the same command without a view axis.

The profile move grip commits on release. `ArchitectProjectionSnap.decorative`
matches profile contours to
visible walls, wall layers in section, and opening edges. Stretch grips are
available in elevations. The studio edits profile dimensions and can delete
the selected model through the same project history as the projection menu.

The candidate picker previews a dashed projection outline until the user
confirms the displayed element. Confirmed selections use
`ArchitectSelectionActionBar`. `ArchitectOpeningDimensions` provides the same
width, height and sill controls as the plan, while projection commands update
the opening on its owning storey.
Clearance editing uses the dimension labels on the drawing. The selection
painter keeps those labels clear of the quick controls and gives them tap
targets in the semantics tree.

`[TAG:ARCH_PROJECTION_MOVE_PREVIEW]` handles wall and roof translation. The
move action arms an offset grip. Dragging the element body continues to pan.
Dragging the grip or entering an exact offset stages a preview and Apply
commits once through `ArchitectProjectionEditing.move`. Section movement is
vertical and the roof keeps its existing snap toggle and group semantics.
The fallback section menu uses `promptToLiftSectionRoof` for exact vertical
displacement.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:ARCH_EDITOR_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-WIDGET]` | `[TAG:ARCH_EDITOR_WIDGET]` | Declarations: `navigateArchitectProjection`, `ArchitectProjectionEditor` |
| `[SEC-02-STATE]` | `[TAG:ARCH_EDITOR_STATE]` | `_ProjectionEditorState` state fields (28 fields: `_candidates`, `_candidateProject`, `_candidateScreenOrigin`, `_touchInput`, `_pendingSelection`) |
| `[SEC-03-CORE]` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | Core Operations & Helpers: `label`, `apply`, `didUpdateWidget`, `updateDrag` (10 methods) |
| `[SEC-04-CORE]` | `[TAG:ARCH_EDITOR_PROPERTIES]` | Core Operations & Helpers: `properties`, `moveNumber` (2 methods) |
| `[SEC-05-CORE]` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | `contextMenu`, `_duplicateDecorative`, `_hitDecorativeMoveHandle`, `_hitDecorativeStretchHandle` |
| `[SEC-06-HITS]` | `[TAG:ARCH_EDITOR_HIT_TESTING]` | Hit Testing & Candidate Picking: `_pickDrawingOverlay` (1 methods) |
| `[SEC-07-BUILD]` | `[TAG:ARCH_EDITOR_BUILD_LAYOUT]` | `_selectionActions`, `_openingDimensions`, candidate preview and `build` |
| `[SEC-08-WIDGET]` | `[TAG:ARCH_EDITOR_WIDGET_2]` | `_decorativeMoveGrip`, `_decorativeStretchGrips`, `_ProjectionSelectionPainter`, `_ProjectionNumberDialog` |

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `navigateArchitectProjection` | function | 0 | `void navigateArchitectProjection(` |
| `ArchitectProjectionEditor` | class | 18 | `class ArchitectProjectionEditor extends StatefulWidget` |
| `_ProjectionEditorState` | class | 49 | `class _ProjectionEditorState extends State<ArchitectProjectionEditor>` |
| `_decorativeStretchGrips` | function | 0 | `List<ArchitectOffsetGrip> _decorativeStretchGrips(` |
| `_ProjectionSelectionPainter` | class | 15 | `class _ProjectionSelectionPainter extends CustomPainter` |
| `_ProjectionNumberDialog` | class | 6 | `class _ProjectionNumberDialog extends StatefulWidget` |
| `_ProjectionNumberDialogState` | class | 2 | `class _ProjectionNumberDialogState extends State<_ProjectionNumberDialog>` |

---

## 4. Method & Action Directory (37 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `navigateArchitectProjection` | `(top-level)` | `[TAG:ARCH_EDITOR_WIDGET]` | void navigateArchitectProjection( |
| `Function` | `ArchitectProjectionEditor` | `[TAG:ARCH_EDITOR_WIDGET]` | final Offset Function(Offset) toView, toScreen |
| `Function` | `ArchitectProjectionEditor` | `[TAG:ARCH_EDITOR_WIDGET]` | final void Function(Offset, double, Offset)? onNavigate |
| `Function` | `ArchitectProjectionEditor` | `[TAG:ARCH_EDITOR_WIDGET]` | final String? Function(Offset)? hitDrawingOverlay |
| `Function` | `ArchitectProjectionEditor` | `[TAG:ARCH_EDITOR_WIDGET]` | final void Function(String, Offset, {required bool contextMenu})? onPickDra |
| `Function` | `ArchitectProjectionEditor` | `[TAG:ARCH_EDITOR_WIDGET]` | final Future<void> Function( ArchitectDecorativeElement element, String sto |
| `ArchitectProjectionEditor` | `ArchitectProjectionEditor` | `[TAG:ARCH_EDITOR_WIDGET]` | const ArchitectProjectionEditor({ super.key, this.onPropertiesPreview, requ |
| `createState` | `ArchitectProjectionEditor` | `[TAG:ARCH_EDITOR_WIDGET]` | State<ArchitectProjectionEditor> createState() |
| `initState` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | void initState() |
| `_selectPending` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | void _selectPending() |
| `_chooseCandidate` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | void _chooseCandidate(int index) |
| `updateDrag` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | void updateDrag(Offset point) |
| `didUpdateWidget` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | void didUpdateWidget(covariant ArchitectProjectionEditor oldWidget) |
| `dispose` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | void dispose() |
| `apply` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | bool apply(ArchitectProject Function() operation) |
| `label` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | String label(ArchitectOpeningDistance kind) |
| `number` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | Future<double?> number(String title, double value, {bool signed = false}) |
| `editDistance` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CORE_LOGIC]` | Future<void> editDistance(ArchitectOpeningMeasure measure) async |
| `moveNumber` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_PROPERTIES]` | Future<void> moveNumber(bool horizontal) async |
| `properties` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_PROPERTIES]` | Future<void> properties() async |
| `align` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | void align(String side) |
| `_hitDecorativeStretchHandle` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | bool? _hitDecorativeStretchHandle(Offset localPosition) |
| `_deleteDecorative` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | bool _deleteDecorative(ArchitectProjectedElement ref) |
| `_duplicateDecorative` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | Future<void> _duplicateDecorative(ArchitectProjectedElement ref) async |
| `_hitDecorativeMoveHandle` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | bool _hitDecorativeMoveHandle(Offset localPosition) |
| `startPitch` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | void startPitch() |
| `contextMenu` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_CONTEXT_MENU]` | Future<void> contextMenu(Offset local, Offset global) async |
| `_pickDrawingOverlay` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_HIT_TESTING]` | bool _pickDrawingOverlay(Offset local, |
| `build` | `_ProjectionEditorState` | `[TAG:ARCH_EDITOR_BUILD_LAYOUT]` | Widget build(BuildContext context) |
| `_decorativeMoveGrip` | `(top-level)` | `[TAG:ARCH_EDITOR_WIDGET_2]` | ArchitectOffsetGrip _decorativeMoveGrip( |
| `_decorativeStretchGrips` | `(top-level)` | `[TAG:ARCH_EDITOR_WIDGET_2]` | List<ArchitectOffsetGrip> _decorativeStretchGrips( |
| `Function` | `_ProjectionSelectionPainter` | `[TAG:ARCH_EDITOR_WIDGET_2]` | final Offset Function(Offset) screen |
| `_ProjectionSelectionPainter` | `_ProjectionSelectionPainter` | `[TAG:ARCH_EDITOR_WIDGET_2]` | _ProjectionSelectionPainter( this.path, this.delta, this.screen, this.measu |
| `paint` | `_ProjectionSelectionPainter` | `[TAG:ARCH_EDITOR_WIDGET_2]` | void paint(Canvas canvas, Size size) |
| `shouldRepaint` | `_ProjectionSelectionPainter` | `[TAG:ARCH_EDITOR_WIDGET_2]` | bool shouldRepaint(covariant _ProjectionSelectionPainter oldDelegate) |
| `_ProjectionNumberDialog` | `_ProjectionNumberDialog` | `[TAG:ARCH_EDITOR_WIDGET_2]` | const _ProjectionNumberDialog({ required this.title, required this.unit, re |
| `createState` | `_ProjectionNumberDialog` | `[TAG:ARCH_EDITOR_WIDGET_2]` | State<_ProjectionNumberDialog> createState() |
| `build` | `_ProjectionNumberDialogState` | `[TAG:ARCH_EDITOR_WIDGET_2]` | Widget build(BuildContext context) |

---

## 5. Key State Fields & Controllers Registry (55 fields)

- `onPropertiesPreview` (`ValueChanged<ArchitectProject?>?`)
- `controller` (`ArchitectCommandController`)
- `paths` (`Map<String, Path>`)
- `roofProfiles` (`Map<String, Path>`)
- `right` (`Offset origin,`)
- `elevation` (`bool`)
- `onMissTap` (`ValueChanged<Offset>?`)
- `scale` (`double`)
- `initialSelection` (`String?`)
- `handleLength` (`double`)
- `geometryLoading` (`bool`)
- `_candidates` (`ArchitectSelectionCandidates?`)
- `_candidateProject` (`ArchitectProject?`)
- `_candidateScreenOrigin` (`Offset?`)
- `_touchInput` (`bool`)
- `_pendingSelection` (`String?`)
- `id` (`String?`)
- `dragStart` (`Offset?`)
- `delta` (`Offset`)
- `lastScale` (`double`)
- `roofSnapEnabled` (`bool`)
- `pitchEditing` (`bool`)
- `pitchSnap` (`ArchitectProjectionSnap?`)
- `dragSnap` (`ArchitectProjectionSnap?`)
- `snapContact` (`Offset?`)
- `dragPath` (`Path?`)
- `_pointers` (`var`)
- `_pointerDownView` (`Offset?`)
- `_pointerDownHit` (`String?`)
- `error` (`String?`)
- `_errorTimer` (`Timer?`)
- `_contextHold` (`Timer?`)
- `_contextDown` (`Offset?`)
- `_pipeSelectionRevision` (`int`)
- `_stretchingIsLeft` (`bool?`)
- `measureRects` (`var`)
- `project` (`ArchitectProject`)
- `selected` (`ArchitectProjectedElement?`)
- `measures` (`List<ArchitectOpeningMeasure>`)
- `path` (`Path?`)
- `delta` (`Offset`)
- `measures` (`List<ArchitectOpeningMeasure>`)
- `rects` (`Map<ArchitectOpeningMeasure, Rect>`)
- `unit` (`ArchitectUnit`)
- `fontFamily` (`String?`)
- *+10 additional fields in source*
