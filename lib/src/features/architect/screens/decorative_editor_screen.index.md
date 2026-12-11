# Decorative Editor Screen — Reference & Navigation Map
> **Path**: `lib/src/features/architect/screens/decorative_editor_screen.dart`  
> **Primary class**: `_DecorativeEditorScreenState` (+2 more)  
> **Important**: Treat this map as a discovery aid, not a specification. Verify concrete symbols, anchors, and behavior in the current source with `rg -n`.

---

## 1. How to use this map

1. Use this map to find the relevant section tag, class, or method name.
2. Search the current Dart source with `rg -n "\[TAG:<NAME>\]|<SymbolName>" lib/src/features/architect/screens/decorative_editor_screen.dart`.
3. For behavior changes, read the target implementation and its immediate callers/callees; follow the Reference-First protocol in `AGENTS.md` / `GEMINI.md`.

The Facade and Section tabs share `ArchitectTransformPointInput` with the plan
touch lift, `ArchitectProfileSnap`, the dimension dialogs, and
`ArchitectProfileDraftGeometry` with `ArchitectDecorativeDraftingOverlay`.
Within `_build2dViewEditor`, `ArchitectProfileShapeMenu` selects freeform,
rectangle, circle, or strip for outline drafting. The strip previews and
commits use the same offset contour and holes. `ArchitectProfileReference` builds nearby
project outlines when editing a placed profile. Vertex and edge edits go
through `ArchitectPolygonEditor`. The host route owns project commands for a
placed profile, and the library service owns custom templates.

---

## 2. Source section registry

| Section ID | Tag | Description & Primary Responsibilities |
| :--- | :--- | :--- |
| `[SEC-00-IMPORTS]` | `[TAG:DECORATIVE_STUDIO_IMPORTS]` | Package, model, service, and widget imports |
| `[SEC-01-WIDGET]` | `[TAG:DECORATIVE_STUDIO_WIDGET]` | Route inputs and modes |
| `[SEC-02-STATE]` | `[TAG:DECORATIVE_STUDIO_STATE]` | Contour, reference and orbit state |
| `[SEC-03-COMMITS]` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Exact dimensions, library and project edits |
| `[SEC-04-BUILD]` | `[TAG:DECORATIVE_STUDIO_CONTROLS]` | Menus, dimensions and tabs |
| `[SEC-05-CONTOURS]` | `[TAG:DECORATIVE_STUDIO_CONTOURS]` | Contour drafting, snapping, gestures and preview |
| `[SEC-06-PREVIEW]` | `[TAG:DECORATIVE_STUDIO_PREVIEW]` | Orbit control and solid preview painter |

---

## 3. Classes, Enums & Top-Level Declarations

| Symbol | Kind | Members | Signature / Heritage |
| :--- | :--- | :--- | :--- |
| `_OpeningShape` | enum | 0 | `enum _OpeningShape` |
| `_ContourAction` | enum | 0 | `enum _ContourAction` |
| `DecorativeEditorScreen` | class | 12 | `class DecorativeEditorScreen extends StatefulWidget` |
| `_DecorativeEditorScreenState` | class | 38 | `class _DecorativeEditorScreenState extends State<DecorativeEditorScreen>` |
| `_Decorative3dPreviewPainter` | class | 8 | `class _Decorative3dPreviewPainter extends CustomPainter` |

---

## 4. Method & Action Directory (23 methods indexed)

| Method / Handler | Class | Section Tag | Summary / Signature |
| :--- | :--- | :--- | :--- |
| `Function` | `DecorativeEditorScreen` | `[TAG:DECORATIVE_STUDIO_WIDGET]` | final bool Function()? onDeletePlacedElement |
| `DecorativeEditorScreen` | `DecorativeEditorScreen` | `[TAG:DECORATIVE_STUDIO_WIDGET]` | const DecorativeEditorScreen({ super.key, this.initialElement, this.unit =  |
| `createState` | `DecorativeEditorScreen` | `[TAG:DECORATIVE_STUDIO_WIDGET]` | State<DecorativeEditorScreen> createState() |
| `Function` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_STATE]` | Offset Function(Offset)? _dragToLocal |
| `initState` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_STATE]` | void initState() |
| `_loadReferences` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_STATE]` | Future<void> _loadReferences() async |
| `dispose` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_STATE]` | void dispose() |
| `_promptDimension` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Future<void> _promptDimension( |
| `_chooseSave` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Future<bool?> _chooseSave({required bool canOverwrite}) |
| `_libraryTemplate` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | ArchitectDecorativeElement? _libraryTemplate( ArchitectDecorativeLibrarySer |
| `_saveToLibrary` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Future<ArchitectDecorativeElement?> _saveToLibrary( |
| `_applyAndClose` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Future<void> _applyAndClose() async |
| `_deleteModel` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Future<void> _deleteModel() async |
| `_cancelOpening` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | void _cancelOpening() |
| `_showContourError` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | void _showContourError(String message) |
| `_confirmEdgeOffset` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Future<void> _confirmEdgeOffset( |
| `_finishCorners` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_COMMANDS]` | Future<void> _finishCorners( |
| `build` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_CONTROLS]` | Widget build(BuildContext context) |
| `_build2dViewEditor` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_CONTOURS]` | Widget _build2dViewEditor( |
| `_build3dPreview` | `_DecorativeEditorScreenState` | `[TAG:DECORATIVE_STUDIO_PREVIEW]` | Widget _build3dPreview(BuildContext context) |
| `_Decorative3dPreviewPainter` | `_Decorative3dPreviewPainter` | `[TAG:DECORATIVE_STUDIO_PREVIEW]` | const _Decorative3dPreviewPainter({ required this.mesh, required this.eleme |
| `paint` | `_Decorative3dPreviewPainter` | `[TAG:DECORATIVE_STUDIO_PREVIEW]` | void paint(Canvas canvas, Size size) |
| `shouldRepaint` | `_Decorative3dPreviewPainter` | `[TAG:DECORATIVE_STUDIO_PREVIEW]` | bool shouldRepaint(covariant _Decorative3dPreviewPainter oldDelegate) |

---

## 5. Key State Fields & Controllers Registry (35 fields)

- `initialElement` (`ArchitectDecorativeElement?`)
- `unit` (`ArchitectUnit`)
- `decimals` (`int`)
- `startsInSection` (`bool`)
- `editingPlacedElement` (`bool`)
- `handleLength` (`double`)
- `onDeleteTemplate` (`ValueChanged<String>?`)
- `project` (`ArchitectProject?`)
- `storey` (`ArchitectStorey?`)
- `_tabController` (`TabController`)
- `_element` (`ArchitectDecorativeElement`)
- `_nameController` (`TextEditingController`)
- `_openingPoints` (`var`)
- `_openingAim` (`ArchitectSnapResult?`)
- `_openingInvalid` (`bool`)
- `_contourEditor` (`var`)
- `_contourEdgeMode` (`ArchitectPolygonEdgeMode`)
- `_dragFront` (`bool?`)
- `_contourView` (`var`)
- `_references` (`var`)
- `_loadingReferences` (`var`)
- `_referencePaths` (`var`)
- `_contourDown` (`Offset?`)
- `_contourGestureScale` (`double`)
- `_navigatingContour` (`bool`)
- `_yaw` (`double`)
- `_pitch` (`double`)
- `_zoom` (`double`)
- `_savedTemplateId` (`String?`)
- `_saving` (`bool`)
- `mesh` (`List<Triangle3D>`)
- `element` (`ArchitectDecorativeElement`)
- `yaw` (`double`)
- `pitch` (`double`)
- `zoom` (`double`)
