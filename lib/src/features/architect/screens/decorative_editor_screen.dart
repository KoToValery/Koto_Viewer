import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../widgets/architect_draft_action_button.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../dxf_3d_viewer/models/mesh_3d.dart';
import '../models/architect_project.dart';
import '../models/architect_contour.dart';
import '../rendering/architect_offset_grip.dart';
import '../rendering/architect_decorative_studio_painter.dart';
import '../rendering/architect_snap_helper.dart';
import '../services/architect_decorative_geometry.dart';
import '../services/architect_decorative_library_service.dart';
import '../services/architect_polygon_geometry.dart';
import '../services/architect_polygon_editor.dart';
import '../services/architect_polygon_displacement.dart';
import '../services/architect_chamfer_fillet.dart';
import '../services/architect_profile_draft_geometry.dart';
import '../services/architect_profile_reference.dart';
import '../services/architect_profile_snap.dart';
import '../widgets/architect_chamfer_fillet_dialog.dart';
import '../widgets/architect_decorative_bar.dart';
import '../widgets/architect_dialog.dart';
import '../widgets/architect_numeric_keypad.dart';
import '../widgets/architect_profile_segment_input.dart';
import '../widgets/architect_profile_shape_menu.dart';
import '../widgets/architect_transform_point_input.dart';

// ============================================================================
// MASTER DECORATIVE EDITOR SCREEN LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'decorative_editor_screen.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-WIDGET]  [TAG:DECORATIVE_STUDIO_WIDGET] Route inputs and modes
// [SEC-02-STATE]   [TAG:DECORATIVE_STUDIO_STATE] Contour, reference and orbit state
// [SEC-03-COMMITS] [TAG:DECORATIVE_STUDIO_COMMANDS] Exact dimensions, library and project edits
// [SEC-04-BUILD]   [TAG:DECORATIVE_STUDIO_CONTROLS] Menus, dimensions and tabs
// [SEC-05-CONTOURS] [TAG:DECORATIVE_STUDIO_CONTOURS] Contour drafting, snapping, gestures and preview
// [SEC-06-PREVIEW] [TAG:DECORATIVE_STUDIO_PREVIEW] Orbit control and solid preview painter
// ============================================================================

// === SECTION: [SEC-01-WIDGET] EDITOR ROUTE ===
// --- SUBSECTION: [TAG:DECORATIVE_STUDIO_WIDGET] Route inputs and modes ---
enum _OpeningShape { outline, polygon, rectangle, clear }

enum _ContourAction { move, pull, extend, removePoint, deleteOpening }

class DecorativeEditorScreen extends StatefulWidget {
  final ArchitectDecorativeElement? initialElement;
  final ArchitectUnit unit;
  final int decimals;
  final bool startsInSection;
  final bool editingPlacedElement;
  final double handleLength;
  final bool Function()? onDeletePlacedElement;
  final ValueChanged<String>? onDeleteTemplate;
  final ArchitectProject? project;
  final ArchitectStorey? storey;

  const DecorativeEditorScreen({
    super.key,
    this.initialElement,
    this.unit = ArchitectUnit.centimeters,
    this.decimals = 1,
    this.startsInSection = false,
    this.editingPlacedElement = false,
    this.handleLength = ArchitectOffsetGrip.defaultLength,
    this.onDeletePlacedElement,
    this.onDeleteTemplate,
    this.project,
    this.storey,
  });

  @override
  State<DecorativeEditorScreen> createState() => _DecorativeEditorScreenState();
}

class _DecorativeEditorScreenState extends State<DecorativeEditorScreen>
    with SingleTickerProviderStateMixin {
  // === SECTION: [SEC-02-STATE] EDITOR STATE ===
  // --- SUBSECTION: [TAG:DECORATIVE_STUDIO_STATE] Contour, reference and orbit state ---
  late TabController _tabController;
  late ArchitectDecorativeElement _element;
  late TextEditingController _nameController;
  ({bool front, _OpeningShape shape})? _opening;
  final _openingPoints = <Offset>[];
  ArchitectSnapResult? _openingAim;
  bool _openingInvalid = false;
  ArchitectProfileShape _outlineShape = ArchitectProfileShape.freeform;
  Offset _stripDimensions = const Offset(.12, .05);
  final _contourEditor = ArchitectPolygonEditor();
  ArchitectPolygonEdgeMode _contourEdgeMode = ArchitectPolygonEdgeMode.pull;
  ({bool front, int ring, int? index, bool edge})? _selectedHandle;
  ({bool front, int ring, List<Offset> points})? _edgePreview;
  bool? _dragFront;
  Offset Function(Offset)? _dragToLocal;
  final _contourView = <bool, ({Size fit, double zoom, Offset pan})>{};
  final _references = <bool, ArchitectProfileReference?>{};
  final _loadingReferences = <bool>{};
  final _referencePaths =
      <bool, ({ArchitectDecorativeElement element, List<Path> paths})>{};
  Offset? _contourDown;
  double _contourGestureScale = 1;
  bool _navigatingContour = false;

  // 3D Orbit camera state
  double _yaw = -0.65;
  double _pitch = 0.42;
  double _zoom = 1.0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      initialIndex: widget.startsInSection ? 1 : 0,
      vsync: this,
    );
    _element =
        widget.initialElement ??
        const ArchitectDecorativeElement(
          id: '',
          frontPolygon: [],
          sidePolygon: [],
        );
    _nameController = TextEditingController(text: _element.name);
    _tabController.addListener(_loadReferences);
    _loadReferences();
  }

  Future<void> _loadReferences() async {
    final tab = _tabController.index;
    final project = widget.project;
    final storey = widget.storey;
    if (tab == 2 || project == null || storey == null) return;
    final front = tab == 0;
    if (_references.containsKey(front) || !_loadingReferences.add(front)) {
      return;
    }
    final reference = await ArchitectProfileReference.build(
      project: project,
      storey: storey,
      element: _element,
      front: front,
    );
    if (!mounted) return;
    setState(() {
      _loadingReferences.remove(front);
      _references[front] = reference;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // === SECTION: [SEC-03-COMMITS] GEOMETRY AND MODEL COMMANDS ===
  // --- SUBSECTION: [TAG:DECORATIVE_STUDIO_COMMANDS] Exact dimensions, library and project edits ---
  Future<void> _promptDimension({
    required String title,
    required double currentMetres,
    required ValueChanged<double> onChanged,
    bool allowZero = false,
  }) async {
    final result = await showArchitectProfileLength(
      context,
      title: title,
      metres: currentMetres,
      unit: widget.unit,
      decimals: widget.decimals,
      minimum: allowZero ? 0 : .005,
    );
    if (result != null && mounted) {
      setState(() {
        onChanged(result);
        _contourView.clear();
      });
    }
  }

  Future<bool?> _chooseSave({required bool canOverwrite}) => showDialog<bool>(
    context: context,
    builder: (ctx) => architectAlertDialog(
      title: Text(ctx.l10n.save),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canOverwrite)
            ListTile(
              key: const ValueKey('decorative-save-overwrite'),
              title: Text(ctx.l10n.architectDecorativeOverwrite),
              onTap: () => Navigator.pop(ctx, false),
            ),
          ListTile(
            key: const ValueKey('decorative-save-new'),
            title: Text(ctx.l10n.architectDecorativeSaveNewProfile),
            onTap: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(ctx.l10n.cancel),
        ),
      ],
    ),
  );

  String? _savedTemplateId;
  bool _saving = false;

  ArchitectDecorativeElement? _libraryTemplate(
    ArchitectDecorativeLibraryService library,
  ) => library.customTemplates
      .where(
        (item) =>
            item.id == (_savedTemplateId ?? _element.id) ||
            (_savedTemplateId == null && item.id == _element.presetId),
      )
      .firstOrNull;

  Future<ArchitectDecorativeElement?> _saveToLibrary({bool? asNew}) async {
    if (_saving || !_element.hasValidGeometry || _opening != null) return null;
    _saving = true;
    try {
      final library = ArchitectDecorativeLibraryService.instance;
      await library.init();
      if (!mounted) return null;
      final template = _libraryTemplate(library);
      final create = asNew ?? await _chooseSave(canOverwrite: template != null);
      if (!mounted || create == null || (!create && template == null)) {
        return null;
      }
      final saved = await library.saveTemplate(
        _element.copyWith(
          id: template?.id ?? _element.id,
          name: _nameController.text.trim(),
          isPreset: false,
        ),
        asNew: create,
      );
      if (!mounted) return null;
      setState(() => _savedTemplateId = saved.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.architectDecorativeSavedMsg)),
      );
      return saved;
    } finally {
      _saving = false;
    }
  }

  Future<void> _applyAndClose() async {
    if (_saving || !_element.hasValidGeometry || _opening != null) return;
    if (!widget.editingPlacedElement) {
      final library = ArchitectDecorativeLibraryService.instance;
      await library.init();
      if (!mounted) return;
      if (_libraryTemplate(library) == null) {
        final saved = await _saveToLibrary(asNew: true);
        if (mounted && saved != null) Navigator.pop(context, saved);
        return;
      }
    }
    final asNew = await _chooseSave(canOverwrite: true);
    if (!mounted || asNew == null) return;
    if (asNew) {
      await _saveToLibrary(asNew: true);
      return;
    }
    final saved = widget.editingPlacedElement
        ? null
        : await _saveToLibrary(asNew: false);
    if (!mounted) return;
    Navigator.pop(
      context,
      saved ?? _element.copyWith(name: _nameController.text.trim()),
    );
  }

  Future<void> _deleteModel() async {
    if (_saving) return;
    final library = ArchitectDecorativeLibraryService.instance;
    final template = widget.editingPlacedElement
        ? null
        : _libraryTemplate(library);
    final l = context.l10n;
    final name = _nameController.text.trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => architectAlertDialog(
        title: Text(l.architectDecorativeDeleteModel),
        content: Text(
          l.architectDecorativeDeleteModelConfirm(
            template?.localizedPresetName(l) ??
                (name.isEmpty ? _element.localizedPresetName(l) : name),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    if (widget.editingPlacedElement) {
      if (widget.onDeletePlacedElement?.call() == true) {
        Navigator.pop(context);
      }
      return;
    }

    _saving = true;
    try {
      if (template != null && await library.deleteTemplate(template.id)) {
        widget.onDeleteTemplate?.call(template.id);
      }
      if (!mounted) return;
      setState(() {
        _element = const ArchitectDecorativeElement(
          id: '',
          frontPolygon: [],
          sidePolygon: [],
        );
        _nameController.clear();
        _savedTemplateId = null;
        _selectedHandle = null;
        _contourView.clear();
        _cancelOpening();
      });
    } finally {
      _saving = false;
    }
  }

  void _cancelOpening() {
    _opening = null;
    _openingPoints.clear();
    _openingAim = null;
    _openingInvalid = false;
  }

  void _showContourError(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _confirmEdgeOffset({
    required bool front,
    required int ring,
    required ArchitectPolygonDisplacement drag,
    required List<Offset> preview,
    required bool Function(List<Offset>) fits,
    required void Function(List<Offset>) apply,
  }) async {
    final unit = widget.unit;
    final l = context.l10n;
    setState(() => _edgePreview = (front: front, ring: ring, points: preview));
    final value = await ArchitectNumericKeypad.showInputDialog(
      context,
      title: l.architectPolygonExactOffset,
      unitLabel: unit.symbol,
      initialText: unit
          .toUnit(drag.distance.abs())
          .toStringAsFixed(widget.decimals),
      decimals: widget.decimals,
      min: 0,
      validate: (value) {
        final points = drag.atDistance(
          unit.fromUnit(value) * drag.distance.sign,
          pruneEdgeVertices: true,
        );
        return points != null && fits(points)
            ? null
            : ring == 0
            ? l.architectDecorativeInvalidProfile
            : l.architectCutOpeningInvalid;
      },
      applyLabel: l.save,
    );
    if (!mounted) return;
    setState(() {
      _edgePreview = null;
      if (value == null) return;
      final next = drag.atDistance(
        unit.fromUnit(value) * drag.distance.sign,
        pruneEdgeVertices: true,
      );
      if (next == null || !fits(next)) return;
      apply(next);
      if (next.length != drag.polygon.length) {
        _selectedHandle = (front: front, ring: ring, index: null, edge: false);
      }
    });
  }

  Future<void> _finishCorners({
    required List<Offset> points,
    required int? vertex,
    required bool fillet,
    required bool Function(List<Offset>) valid,
    required void Function(List<Offset>) apply,
  }) async {
    if (!BimPolygonGeometry.valid(points)) {
      _showContourError(context.l10n.architectDecorativeInvalidProfile);
      return;
    }
    final shortest = [
      for (var i = 0; i < points.length; i++)
        (points[i] - points[(i + 1) % points.length]).distance,
    ].reduce(math.min);
    final unit = widget.unit;
    List<Offset> candidate(double value, bool all) {
      final index = all ? null : vertex;
      return fillet
          ? ArchitectChamferFillet.polygonFillet(
              points,
              vertexIndex: index,
              radius: value,
            )
          : ArchitectChamferFillet.polygonChamfer(
              points,
              vertexIndex: index,
              distance: value,
            );
    }

    final options = await showArchitectChamferFilletDialog(
      context,
      unitToMeters: unit.scaleToMeters,
      unitSymbol: unit.symbol,
      initialIsFillet: fillet,
      initialValue: shortest * .12,
      decimals: math.max(widget.decimals, architectNumericDecimals(unit)),
      canApplyToAll: vertex != null,
      accepts: (value, all) {
        final next = candidate(value, all);
        return !listEquals(next, points) && valid(next);
      },
    );
    if (!mounted || options == null) return;
    final next = candidate(options.value, options.applyToAll);
    if (listEquals(next, points) || !valid(next)) {
      _showContourError(context.l10n.architectChamferFilletInvalid);
      return;
    }
    setState(() {
      apply(next);
      final selected = _selectedHandle;
      if (selected != null) {
        _selectedHandle = (
          front: selected.front,
          ring: selected.ring,
          index: null,
          edge: false,
        );
      }
    });
  }

  // === SECTION: [SEC-04-BUILD] STUDIO CONTROLS ===
  // --- SUBSECTION: [TAG:DECORATIVE_STUDIO_CONTROLS] Menus, dimensions and tabs ---
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final templates =
        ArchitectDecorativeLibraryService.instance.customTemplates;
    final canSave = _opening == null && _element.hasValidGeometry;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          MediaQuery.sizeOf(context).width < 480
              ? l.architectDecorativeEditStudio
              : l.architectDecorativeStudioTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            key: const ValueKey('decorative-studio-save-library'),
            tooltip: l.architectDecorativeSaveLibrary,
            onPressed: canSave ? _saveToLibrary : null,
            icon: const AppIcon(AppIconId.bookmarkAdd),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ArchitectDraftActionButton(
              buttonKey: const ValueKey('decorative-studio-apply'),
              onPressed: canSave ? _applyAndClose : null,
              confirm: true,
              tooltip: l.save,
            ),
          ),
          PopupMenuButton<bool>(
            key: const ValueKey('decorative-studio-menu'),
            enabled:
                _opening == null &&
                (widget.editingPlacedElement
                    ? widget.onDeletePlacedElement != null
                    : _element.frontPolygon.isNotEmpty ||
                          _element.sidePolygon.isNotEmpty),
            onSelected: (_) => _deleteModel(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: true,
                child: AppMenuLabel(
                  icon: AppIconId.delete,
                  child: Text(l.architectDecorativeDeleteModel),
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          onTap: (tab) {
            final draft = _opening;
            if (draft != null && tab != (draft.front ? 0 : 1)) {
              setState(_cancelOpening);
            }
          },
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(
              icon: const Icon(Icons.crop_original, size: 18),
              text: l.architectDecorativeTabFront,
            ),
            Tab(
              icon: const Icon(Icons.architecture, size: 18),
              text: l.architectDecorativeTabProfile,
            ),
            Tab(
              icon: const Icon(Icons.view_in_ar, size: 18),
              text: l.architectDecorativeTab3D,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Top Preset & Dimensions Bar
          Container(
            color: colors.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (templates.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final preset in templates)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              selected:
                                  (_savedTemplateId ?? _element.id) ==
                                  preset.id,
                              label: Text(preset.localizedPresetName(l)),
                              onSelected: (_) {
                                setState(() {
                                  _savedTemplateId = preset.id;
                                  if (!widget.editingPlacedElement) {
                                    _nameController.text = preset.name;
                                  }
                                  _element = _element.copyWith(
                                    presetId: preset.presetId,
                                    frontRotation: preset.frontRotation,
                                    frontMirrored: preset.frontMirrored,
                                    projectionTransform:
                                        preset.projectionTransform,
                                    clearPresetId: preset.presetId == null,
                                    frontPolygon: preset.frontPolygon,
                                    frontHoles: preset.frontHoles,
                                    sidePolygon: preset.sidePolygon,
                                    sideHoles: preset.sideHoles,
                                    spanLength: preset.spanLength,
                                    depth: preset.depth,
                                    frameWidth: preset.frameWidth,
                                    clearFrameWidth: preset.frameWidth == null,
                                    material: preset.material,
                                    customColor: preset.customColor,
                                    clearCustomColor:
                                        preset.customColor == null,
                                  );
                                  _selectedHandle = null;
                                  _contourView.clear();
                                  _cancelOpening();
                                });
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                if (templates.isNotEmpty) const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 140,
                        child: TextField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l.architectPropertyName,
                            hintText: _element.localizedPresetName(l),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ActionChip(
                        key: const ValueKey('studio-width-chip'),
                        label: Text(
                          '${l.architectDecorativeWidth}: ${widget.unit.format(_element.spanLength, decimals: widget.decimals)}',
                        ),
                        onPressed: () => _promptDimension(
                          title: l.architectDecorativeWidth,
                          currentMetres: _element.spanLength,
                          onChanged: (m) => _element = _element.withWidth(m),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ActionChip(
                        key: const ValueKey('studio-height-chip'),
                        label: Text(
                          '${l.architectDecorativeHeight}: ${widget.unit.format(_element.height, decimals: widget.decimals)}',
                        ),
                        onPressed: () => _promptDimension(
                          title: l.architectDecorativeHeight,
                          currentMetres: _element.height,
                          onChanged: (m) => _element = _element.withHeight(m),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ActionChip(
                        key: const ValueKey('studio-depth-chip'),
                        label: Text(
                          '${l.architectDecorativeDepth}: ${widget.unit.format(_element.depth, decimals: widget.decimals)}',
                        ),
                        onPressed: () => _promptDimension(
                          title: l.architectDecorativeDepth,
                          currentMetres: _element.depth,
                          onChanged: (m) => _element = _element.withDepth(m),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ActionChip(
                        key: const ValueKey('studio-frame-chip'),
                        label: Text(
                          (_element.frameWidth ?? 0) <= 1e-4
                              ? l.architectDecorativeSolid
                              : '${l.architectDecorativeFrameWidth}: ${widget.unit.format(_element.frameWidth!, decimals: widget.decimals)}',
                        ),
                        onPressed: () => _promptDimension(
                          title: l.architectDecorativeFrameWidth,
                          currentMetres: _element.frameWidth ?? 0.0,
                          allowZero: true,
                          onChanged: (m) => _element = _element.copyWith(
                            frameWidth: m <= 1e-4 ? null : m,
                            clearFrameWidth: m <= 1e-4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        selected: _element.showOnPlan,
                        label: Text(l.architectDecorativeShowOnPlan),
                        onSelected: (v) => setState(
                          () => _element = _element.copyWith(showOnPlan: v),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main 2D / 3D Canvas Area
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _build2dViewEditor(isFront: true),
                _build2dViewEditor(isFront: false),
                _build3dPreview(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // === SECTION: [SEC-05-CONTOURS] PLANAR PROFILE EDITING ===
  // --- SUBSECTION: [TAG:DECORATIVE_STUDIO_CONTOURS] Contour drafting, snapping, gestures and preview ---
  Widget _build2dViewEditor({required bool isFront}) {
    final l = context.l10n;
    final maxX = isFront ? _element.spanLength : _element.depth;
    final maxY = _element.height;
    final outer = isFront ? _element.frontPolygon : _element.sidePolygon;
    final holes = isFront ? _element.frontHoles : _element.sideHoles;
    final rings = [outer, ...holes];
    final reference = _references[isFront];
    final cachedPaths = _referencePaths[isFront];
    final referencePaths = reference == null
        ? const <Path>[]
        : identical(cachedPaths?.element, _element)
        ? cachedPaths!.paths
        : (_referencePaths[isFront] = (
            element: _element,
            paths: reference.localPaths(_element, front: isFront),
          )).paths;
    final opening = _opening?.front == isFront ? _opening!.shape : null;
    final drawingOutline = opening == _OpeningShape.outline;
    final drawingStrip =
        drawingOutline && _outlineShape == ArchitectProfileShape.strip;
    final drawingCircle =
        drawingOutline && _outlineShape == ArchitectProfileShape.circle;
    final drawingRectangle =
        opening == _OpeningShape.rectangle ||
        (drawingOutline && _outlineShape == ArchitectProfileShape.rectangle);
    final twoPoint = drawingRectangle || drawingCircle;
    final selection = _selectedHandle?.front == isFront
        ? _selectedHandle
        : null;
    final ring = selection != null && selection.ring < rings.length
        ? selection.ring
        : 0;
    final contour = rings[ring];
    final index = selection?.index;
    final edge = selection?.edge ?? false;

    ArchitectDecorativeElement withHoles(List<List<Offset>> next) => isFront
        ? _element.copyWith(frontHoles: next)
        : _element.copyWith(sideHoles: next);

    ArchitectDecorativeElement withRing(
      int which,
      List<Offset> next, {
      bool preview = false,
    }) => which == 0
        ? !preview
              ? _element.withOutline(next, front: isFront)
              : (isFront
                    ? _element.copyWith(frontPolygon: next)
                    : _element.copyWith(sidePolygon: next))
        : withHoles([
            for (final (i, hole) in holes.indexed) i + 1 == which ? next : hole,
          ]);

    // Legacy clipped openings can still be selected and repaired. Every new or
    // edited opening goes through the same contour validation as Cut Opening.
    bool fits(int which, List<Offset> points) {
      if (!points.every((p) => p.isFinite)) {
        return false;
      }
      if (which == 0) {
        return BimPolygonGeometry.valid(points) &&
            holes.every(
              (hole) =>
                  !ArchitectContour.canAdd(outer, const [], hole) ||
                  ArchitectContour.canAdd(points, const [], hole),
            );
      }
      return ArchitectContour.canAdd(outer, [
        for (final (i, hole) in holes.indexed)
          if (i + 1 != which) hole,
      ], points);
    }

    void select(int ring, [int? index, bool edge = false]) {
      _selectedHandle = (front: isFront, ring: ring, index: index, edge: edge);
    }

    void finishContour(List<Offset> points, {bool closeStrip = false}) {
      if (drawingOutline) {
        List<List<Offset>> stripHoles = const [];
        if (drawingStrip) {
          final band = ArchitectProfileDraftGeometry.strip(
            points,
            _stripDimensions.dx,
            closed: closeStrip,
          );
          if (band == null ||
              !band.holes.every(
                (hole) => ArchitectContour.canAdd(band.outer, holes, hole),
              )) {
            setState(() => _openingInvalid = true);
            return;
          }
          points = band.outer;
          stripHoles = band.holes;
        }
        if (!fits(0, points)) {
          setState(() => _openingInvalid = true);
          return;
        }
        setState(() {
          var next = withRing(0, points);
          if (drawingStrip) {
            final offset = (Path()..addPolygon(points, true))
                .getBounds()
                .topLeft;
            final localHoles = ArchitectContour.transform(
              stripHoles,
              (p) => p - offset,
            );
            next = isFront
                ? next
                      .copyWith(
                        frontHoles: [...next.frontHoles, ...localHoles],
                        clearFrameWidth: true,
                      )
                      .withDepth(_stripDimensions.dy)
                : next
                      .copyWith(sideHoles: [...next.sideHoles, ...localHoles])
                      .withWidth(_stripDimensions.dy);
          }
          _element = next;
          _contourView.remove(isFront);
          select(0);
          _cancelOpening();
        });
        return;
      }
      final existing = isFront
          ? ArchitectDecorativeGeometry.frontOpeningsForCut(_element)
          : holes;
      if (!ArchitectContour.canAdd(outer, existing, points)) {
        setState(() => _openingInvalid = true);
        return;
      }
      setState(() {
        _element = withHoles([...existing, List.of(points)]);
        select(existing.length + 1);
        _cancelOpening();
      });
    }

    void pickOpening(Offset point) {
      if (_openingPoints.isNotEmpty && twoPoint) {
        final first = _openingPoints.first;
        finishContour(
          drawingRectangle
              ? ArchitectProfileDraftGeometry.rectangle(first, point)
              : ArchitectProfileDraftGeometry.circle(first, point),
        );
        return;
      }
      if (_openingPoints.length >= 3 && point == _openingPoints.first) {
        finishContour(_openingPoints, closeStrip: true);
        return;
      }
      if (_openingPoints.contains(point)) return;
      setState(() {
        _openingPoints.add(point);
        _openingAim = ArchitectSnapResult(point: point);
        _openingInvalid = false;
      });
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const pad = 44.0;
        final availW = math.max(100.0, constraints.maxWidth - pad * 2);
        final availH = math.max(100.0, constraints.maxHeight - pad * 2 - 48);
        final view = _contourView.putIfAbsent(
          isFront,
          () => (fit: Size(maxX, maxY), zoom: 1, pan: Offset.zero),
        );
        final scale =
            view.zoom *
            math.min(
              availW / math.max(view.fit.width, 0.05),
              availH / math.max(view.fit.height, 0.05),
            );
        final center = Offset(constraints.maxWidth / 2, pad + availH / 2);
        final origin =
            center +
            view.pan +
            Offset(-view.fit.width * scale, view.fit.height * scale) / 2;
        void navigate(Offset delta, double factor, Offset focal) {
          final current = _contourView[isFront] ?? view;
          final zoom = (current.zoom * factor).clamp(.05, 32.0);
          final ratio = zoom / current.zoom;
          setState(
            () => _contourView[isFront] = (
              fit: current.fit,
              zoom: zoom,
              pan:
                  focal -
                  center +
                  delta +
                  (center + current.pan - focal) * ratio,
            ),
          );
        }

        Offset toScreen(Offset p) =>
            origin + Offset(p.dx * scale, -p.dy * scale);
        Offset toLocal(Offset p) =>
            Offset((p.dx - origin.dx) / scale, (origin.dy - p.dy) / scale);
        ArchitectSnapResult snapOpening(Offset raw, bool _) =>
            ArchitectProfileSnap.resolve(
              raw: raw,
              scale: scale,
              closeAt: !twoPoint && _openingPoints.length >= 3
                  ? _openingPoints.first
                  : null,
              anchors: [
                _openingPoints.lastOrNull,
                _openingPoints.firstOrNull,
              ].nonNulls,
              rings: drawingOutline ? rings : const [],
              paths: drawingOutline ? referencePaths : const [],
              snapToGrid: true,
            );

        Future<void> exactDraftSegment() async {
          final anchor = _openingPoints.last;
          final aim = _openingAim?.point ?? anchor;
          final session = _opening;
          final shape = _outlineShape;
          final point = drawingRectangle
              ? await showArchitectProfileCornerInput(
                  context,
                  anchor: anchor,
                  aim: aim,
                  unit: widget.unit,
                  decimals: widget.decimals,
                  minimum: .002,
                )
              : await showArchitectProfileSegmentInput(
                  context,
                  title: drawingCircle
                      ? l.architectRadius
                      : l.architectDecorativeLength,
                  anchor: anchor,
                  aim: aim,
                  unit: widget.unit,
                  decimals: widget.decimals,
                  minimum: drawingCircle ? .002 : .0001,
                );
          if (mounted &&
              point != null &&
              _opening == session &&
              _outlineShape == shape &&
              _openingPoints.lastOrNull == anchor) {
            pickOpening(point);
          }
        }

        final handleLength = math.min(widget.handleLength, pad - 8);
        final dragRing = int.tryParse(_contourEditor.elementId ?? '');
        final editing =
            opening == null && dragRing != null && _dragFront == isFront;
        final pending = _edgePreview?.front == isFront ? _edgePreview : null;
        final previewRing = editing ? dragRing : pending?.ring;
        final preview = editing ? _contourEditor.preview : pending?.points;
        final invalid =
            editing && (_contourEditor.invalid || !fits(dragRing, preview!));
        final grip =
            index == null ||
                index >= contour.length ||
                handleLength == 0 ||
                opening != null
            ? null
            : switch (_contourEditor.leaderLine) {
                (final a, final b) when editing => ArchitectOffsetGrip(
                  toScreen(a),
                  toScreen(b) - toScreen(a),
                ),
                _ => () {
                  final point = edge
                      ? (contour[index] +
                                contour[(index + 1) % contour.length]) /
                            2
                      : contour[index];
                  final handle = edge
                      ? ArchitectPolygonEditor.offsetEdgeHandle(
                          contour,
                          index,
                          scale,
                          handleLength,
                        )
                      : ArchitectPolygonEditor.offsetVertexHandle(
                          contour,
                          index,
                          scale,
                          handleLength,
                        );
                  return ArchitectOffsetGrip(
                    toScreen(point),
                    toScreen(handle) - toScreen(point),
                  );
                }(),
              };

        int? pickRing(Offset screen) {
          if (grip?.hit(screen) == true) return ring;
          final p = toLocal(screen);
          for (final (i, hole) in holes.indexed) {
            if (BimPolygonGeometry.contains(hole, p)) return i + 1;
          }
          final boundary = ArchitectPolygonEditor.hitContour(
            outer,
            holes,
            p,
            scale,
            offsetLengthPx: 0,
          );
          if (boundary != null) return boundary;
          return BimPolygonGeometry.contains(outer, p) ? 0 : null;
        }

        bool startHandle(int ring, Offset screen) => _contourEditor.start(
          ring.toString(),
          rings[ring],
          toLocal(screen),
          scale,
          mode: _contourEdgeMode,
          offsetLengthPx: grip?.hit(screen) == true ? handleLength : 0,
        );

        void endDrag() {
          final which = int.tryParse(_contourEditor.elementId ?? '');
          final next = _contourEditor.preview;
          final canApply =
              which != null &&
              next != null &&
              !_contourEditor.invalid &&
              fits(which, next);
          final offset = canApply && _contourEditor.edge
              ? ArchitectPolygonDisplacement.fromDrag(
                  polygon: rings[which],
                  index: _contourEditor.index!,
                  edge: true,
                  target: _contourEditor.editedPoint!,
                  mode: _contourEditor.edgeMode,
                )
              : null;
          setState(() {
            if (canApply && offset == null) {
              _element = withRing(which, next);
              if (next.length != rings[which].length) select(which);
            }
            _contourEditor.cancel();
            _dragFront = null;
            _dragToLocal = null;
          });
          if (offset != null) {
            _confirmEdgeOffset(
              front: isFront,
              ring: which!,
              drag: offset,
              preview: next!,
              fits: (points) => fits(which, points),
              apply: (points) => _element = withRing(which, points),
            );
          }
        }

        final aim = _openingAim?.point;
        final guide = [
          ..._openingPoints,
          if (aim != null && aim != _openingPoints.lastOrNull) aim,
        ];
        var draft = guide;
        List<List<Offset>> draftHoles = const [];
        if (guide.length >= 2 && twoPoint) {
          draft = drawingRectangle
              ? ArchitectProfileDraftGeometry.rectangle(guide.first, guide.last)
              : ArchitectProfileDraftGeometry.circle(guide.first, guide.last);
        } else if (drawingStrip && guide.length >= 2) {
          final closed = guide.length >= 4 && guide.last == guide.first;
          final strip = ArchitectProfileDraftGeometry.strip(
            closed ? _openingPoints : guide,
            _stripDimensions.dx,
            closed: closed,
          );
          draft = strip?.outer ?? [];
          draftHoles = strip?.holes ?? const [];
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            Listener(
              onPointerDown: (event) => _contourDown = event.localPosition,
              onPointerCancel: (_) => setState(() {
                _contourEditor.cancel();
                _dragFront = null;
                _dragToLocal = null;
                _contourDown = null;
              }),
              onPointerSignal: (event) {
                if (event is PointerScrollEvent) {
                  GestureBinding.instance.pointerSignalResolver.register(
                    event,
                    (_) {
                      navigate(
                        Offset.zero,
                        math.exp(-event.scrollDelta.dy / 240),
                        event.localPosition,
                      );
                    },
                  );
                }
              },
              child: GestureDetector(
                key: ValueKey('studio-contour-${isFront ? 'front' : 'side'}'),
                behavior: HitTestBehavior.opaque,
                onTapUp: opening != null
                    ? null
                    : (details) {
                        final hit = pickRing(details.localPosition);
                        setState(() {
                          if (hit == null) {
                            _selectedHandle = null;
                          } else {
                            final grabbed = startHandle(
                              hit,
                              details.localPosition,
                            );
                            select(
                              hit,
                              grabbed ? _contourEditor.index : null,
                              grabbed && _contourEditor.edge,
                            );
                          }
                          _contourEditor.cancel();
                        });
                      },
                onScaleStart: opening != null
                    ? null
                    : (details) {
                        _contourGestureScale = 1;
                        final down = _contourDown ?? details.localFocalPoint;
                        final hit = details.pointerCount == 1
                            ? pickRing(down)
                            : null;
                        _navigatingContour =
                            hit == null || !startHandle(hit, down);
                        if (!_navigatingContour) {
                          _dragFront = isFront;
                          _dragToLocal = toLocal;
                          setState(
                            () => select(
                              hit!,
                              _contourEditor.index,
                              _contourEditor.edge,
                            ),
                          );
                        }
                      },
                onScaleUpdate: opening != null
                    ? null
                    : (details) {
                        if (details.pointerCount > 1 && !_navigatingContour) {
                          _navigatingContour = true;
                          _contourEditor.cancel();
                          _dragFront = null;
                          _dragToLocal = null;
                        }
                        if (_navigatingContour) {
                          navigate(
                            details.focalPointDelta,
                            details.scale / _contourGestureScale,
                            details.localFocalPoint,
                          );
                          _contourGestureScale = details.scale;
                          return;
                        }
                        final hit = int.tryParse(
                          _contourEditor.elementId ?? '',
                        );
                        final toDragPoint = _dragToLocal;
                        if (hit == null || toDragPoint == null) return;
                        final points = rings[hit];
                        final i = _contourEditor.index!;
                        final anchors = _contourEditor.edge
                            ? [
                                points[(i - 1 + points.length) % points.length],
                                points[(i + 2) % points.length],
                              ]
                            : [
                                points[(i - 1 + points.length) % points.length],
                                points[(i + 1) % points.length],
                              ];
                        setState(
                          () => _contourEditor.update(
                            toDragPoint(details.localFocalPoint),
                            (point) => ArchitectProfileSnap.resolve(
                              raw: point,
                              scale: scale,
                              anchors: anchors,
                              paths: hit == 0 ? referencePaths : const [],
                              snapToGrid: !_contourEditor.edge,
                            ),
                            8 / scale,
                            mergeNonAdjacent: true,
                            pruneEdgeVertices: true,
                          ),
                        );
                      },
                onScaleEnd: opening != null
                    ? null
                    : (_) {
                        if (!_navigatingContour && _dragToLocal != null) {
                          endDrag();
                        }
                        _navigatingContour = false;
                        _contourDown = null;
                      },
                child: CustomPaint(
                  painter: ArchitectDecorativeStudioPainter(
                    element: previewRing != null && preview != null && !invalid
                        ? withRing(previewRing, preview, preview: true)
                        : _element,
                    isFront: isFront,
                    invalid: invalid,
                    toScreen: toScreen,
                    scale: scale,
                    unit: widget.unit,
                    decimals: widget.decimals,
                    previewRing: previewRing,
                    preview: preview,
                    grip: grip,
                    handles: opening != null
                        ? const []
                        : (previewRing == ring ? preview ?? contour : contour),
                    draft: draft,
                    draftHoles: draftHoles,
                    draftGuide: drawingStrip ? guide : const [],
                    showDraftDimensions: !drawingCircle && !drawingStrip,
                    referencePaths: referencePaths,
                    guides: editing
                        ? _contourEditor.activeSnap?.magneticGuides ?? const []
                        : const [],
                  ),
                ),
              ),
            ),
            if (opening != null)
              Positioned.fill(
                child: ArchitectTransformPointInput(
                  key: ValueKey((opening, _outlineShape)),
                  toModel: toLocal,
                  toScreen: toScreen,
                  snap: snapOpening,
                  onAim: (result) => setState(() => _openingAim = result),
                  onPick: (result) => pickOpening(result.point),
                  onNavigate: navigate,
                  offsetGripLength: widget.handleLength,
                  planTouchLift: true,
                  draftAim: _openingAim,
                  localizeSnap: (_) => null,
                ),
              ),
            Positioned(
              right: 8,
              top: 8,
              child: Card(
                child: Row(
                  children: [
                    IconButton(
                      tooltip: l.commandIconZoomOut,
                      onPressed: () => navigate(Offset.zero, 1 / 1.4, center),
                      icon: const AppIcon(AppIconId.zoomOut),
                    ),
                    IconButton(
                      tooltip: l.commandIconZoomIn,
                      onPressed: () => navigate(Offset.zero, 1.4, center),
                      icon: const AppIcon(AppIconId.zoomIn),
                    ),
                    IconButton(
                      tooltip: l.commandUiFitToView,
                      onPressed: () =>
                          setState(() => _contourView.remove(isFront)),
                      icon: const AppIcon(AppIconId.fitView),
                    ),
                  ],
                ),
              ),
            ),
            if (opening != null && _openingInvalid)
              Positioned(
                left: 12,
                right: 12,
                top: 8,
                child: IgnorePointer(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        drawingOutline
                            ? (drawingStrip
                                  ? l.architectDecorativeInvalidStrip
                                  : l.architectDecorativeInvalidProfile)
                            : l.architectCutOpeningInvalid,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Center(
                child: Card(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: opening == null
                        ? [
                            IconButton(
                              key: const ValueKey('studio-draw-outline'),
                              tooltip: l.architectToolDecorativeProfile,
                              onPressed: () => setState(() {
                                _contourEditor.cancel();
                                _selectedHandle = null;
                                _opening = (
                                  front: isFront,
                                  shape: _OpeningShape.outline,
                                );
                              }),
                              icon: const AppIcon(AppIconId.polygon),
                            ),
                            if (outer.isNotEmpty) ...[
                              PopupMenuButton<_OpeningShape>(
                                key: ValueKey(
                                  'studio-hole-mode-${isFront ? 'front' : 'side'}',
                                ),
                                tooltip: l.architectCutOpening,
                                icon: const AppIcon(AppIconId.cutOpening),
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: _OpeningShape.polygon,
                                    child: AppMenuLabel(
                                      icon: AppIconId.polygon,
                                      child: Text(l.architectSheetCropPolygon),
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: _OpeningShape.rectangle,
                                    child: AppMenuLabel(
                                      icon: AppIconId.rectangle,
                                      child: Text(
                                        l.architectSheetCropRectangle,
                                      ),
                                    ),
                                  ),
                                  if (holes.isNotEmpty)
                                    PopupMenuItem(
                                      value: _OpeningShape.clear,
                                      child: Text(
                                        l.architectDecorativeClearHoles,
                                      ),
                                    ),
                                ],
                                onSelected: (shape) => setState(() {
                                  _contourEditor.cancel();
                                  _selectedHandle = null;
                                  if (shape == _OpeningShape.clear) {
                                    _element = withHoles(const []);
                                  } else {
                                    _opening = (front: isFront, shape: shape);
                                  }
                                }),
                              ),
                              if (edge && index != null)
                                IconButton(
                                  tooltip: l.architectSheetCropAddPoint,
                                  icon: const Icon(
                                    Icons.add_location_alt_outlined,
                                  ),
                                  onPressed: () {
                                    final next =
                                        BimPolygonGeometry.insertMidpoint(
                                          contour,
                                          index,
                                        );
                                    if (next == null) return;
                                    setState(() {
                                      _element = withRing(ring, next);
                                      select(ring, index + 1);
                                    });
                                  },
                                ),
                              for (final (fillet, icon, label) in [
                                (false, AppIconId.chamfer, l.architectChamfer),
                                (true, AppIconId.fillet, l.architectFillet),
                              ])
                                IconButton(
                                  key: ValueKey(
                                    fillet ? 'studio-fillet' : 'studio-chamfer',
                                  ),
                                  tooltip: label,
                                  icon: AppIcon(icon),
                                  onPressed: () => _finishCorners(
                                    points: contour,
                                    vertex: edge ? null : index,
                                    fillet: fillet,
                                    valid: (points) => fits(ring, points),
                                    apply: (points) =>
                                        _element = withRing(ring, points),
                                  ),
                                ),
                              PopupMenuButton<_ContourAction>(
                                key: const ValueKey('studio-contour-actions'),
                                tooltip: l.architectApartmentEditContour,
                                icon: const Icon(Icons.more_horiz),
                                itemBuilder: (_) => [
                                  if (edge) ...[
                                    CheckedPopupMenuItem(
                                      value: _ContourAction.move,
                                      checked:
                                          _contourEdgeMode ==
                                          ArchitectPolygonEdgeMode.move,
                                      child: Text(l.architectEdgeMove),
                                    ),
                                    CheckedPopupMenuItem(
                                      value: _ContourAction.pull,
                                      checked:
                                          _contourEdgeMode ==
                                          ArchitectPolygonEdgeMode.pull,
                                      child: Text(l.architectEdgePull),
                                    ),
                                    CheckedPopupMenuItem(
                                      value: _ContourAction.extend,
                                      checked:
                                          _contourEdgeMode ==
                                          ArchitectPolygonEdgeMode
                                              .extendCatheti,
                                      child: Text(l.architectEdgeExtend),
                                    ),
                                  ],
                                  if (!edge &&
                                      index != null &&
                                      contour.length > 3)
                                    PopupMenuItem(
                                      value: _ContourAction.removePoint,
                                      child: Text(
                                        l.architectSheetCropRemovePoint,
                                      ),
                                    ),
                                  if (ring > 0)
                                    PopupMenuItem(
                                      value: _ContourAction.deleteOpening,
                                      child: Text(
                                        l.architectDecorativeDeleteOpening,
                                      ),
                                    ),
                                ],
                                onSelected: (action) {
                                  switch (action) {
                                    case _ContourAction.removePoint:
                                      final next =
                                          BimPolygonGeometry.removeVertex(
                                            contour,
                                            index!,
                                          );
                                      if (next == null || !fits(ring, next)) {
                                        _showContourError(
                                          ring > 0
                                              ? l.architectCutOpeningInvalid
                                              : l.architectDecorativeInvalidProfile,
                                        );
                                        return;
                                      }
                                      setState(() {
                                        _element = withRing(ring, next);
                                        select(ring);
                                      });
                                    case _ContourAction.deleteOpening:
                                      setState(() {
                                        _element = withHoles(
                                          [...holes]..removeAt(ring - 1),
                                        );
                                        _selectedHandle = null;
                                      });
                                    case _ContourAction.move:
                                    case _ContourAction.pull:
                                    case _ContourAction.extend:
                                      setState(
                                        () =>
                                            _contourEdgeMode = switch (action) {
                                              _ContourAction.pull =>
                                                ArchitectPolygonEdgeMode.pull,
                                              _ContourAction.extend =>
                                                ArchitectPolygonEdgeMode
                                                    .extendCatheti,
                                              _ =>
                                                ArchitectPolygonEdgeMode.move,
                                            },
                                      );
                                  }
                                },
                              ),
                            ],
                          ]
                        : [
                            Tooltip(
                              message: drawingStrip
                                  ? l.architectDecorativeHintStrip
                                  : drawingCircle
                                  ? l.architectDecorativeHintArc
                                  : drawingRectangle
                                  ? l.architectMaskRectangleHint
                                  : drawingOutline
                                  ? l.architectDecorativeHintProfile
                                  : opening == _OpeningShape.polygon
                                  ? l.architectCutOpeningHint
                                  : l.architectMaskRectangleHint,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(Icons.help_outline),
                              ),
                            ),
                            if (drawingOutline)
                              ArchitectProfileShapeMenu(
                                key: const ValueKey('studio-profile-shape'),
                                selected: _outlineShape,
                                onSelected: (shape) {
                                  if (shape == _outlineShape) return;
                                  setState(() {
                                    _outlineShape = shape;
                                    _openingPoints.clear();
                                    _openingAim = null;
                                    _openingInvalid = false;
                                  });
                                },
                              ),
                            if (drawingStrip)
                              IconButton(
                                key: const ValueKey('studio-strip-dimensions'),
                                tooltip: l.architectSheetDimensions,
                                icon: const Icon(Icons.tune),
                                onPressed: () async {
                                  final dimensions =
                                      await showArchitectProfileDimensions(
                                        context,
                                        title: l.architectDecorativeStrip,
                                        firstLabel: l.architectDecorativeWidth,
                                        secondLabel: l.architectDecorativeDepth,
                                        metres: _stripDimensions,
                                        unit: widget.unit,
                                        decimals: widget.decimals,
                                        minimum: .005,
                                        secondMinimum: isFront ? .005 : .02,
                                        secondMaximum: isFront ? 20 : 100,
                                      );
                                  if (!mounted || dimensions == null) return;
                                  setState(() {
                                    _stripDimensions = dimensions;
                                    _openingInvalid = false;
                                  });
                                },
                              ),
                            IconButton(
                              tooltip: l.undoAction,
                              onPressed: _openingPoints.isEmpty
                                  ? null
                                  : () => setState(() {
                                      _openingPoints.removeLast();
                                      _openingAim = null;
                                      _openingInvalid = false;
                                    }),
                              icon: const AppIcon(AppIconId.undo),
                            ),
                            if (_openingPoints.isNotEmpty)
                              IconButton(
                                key: const ValueKey('studio-draft-exact'),
                                tooltip: l.architectFenestrationExactDimension,
                                onPressed: exactDraftSegment,
                                icon: const Icon(Icons.calculate_outlined),
                              ),
                            if (aim != null && aim != _openingPoints.lastOrNull)
                              IconButton(
                                key: const ValueKey('studio-draft-point'),
                                tooltip: l.architectDecorativePlacePoint,
                                onPressed: () => pickOpening(aim),
                                icon: const Icon(
                                  Icons.add_location_alt_outlined,
                                ),
                              ),
                            ArchitectDraftActionButton(
                              tooltip: l.cancel,
                              onPressed: () => setState(_cancelOpening),
                            ),
                            if (!twoPoint)
                              ArchitectDraftActionButton(
                                buttonKey: const ValueKey(
                                  'studio-opening-finish',
                                ),
                                tooltip: l.architectDimensionFinish,
                                onPressed:
                                    _openingPoints.length <
                                        (drawingStrip ? 2 : 3)
                                    ? null
                                    : () => finishContour(_openingPoints),
                                confirm: true,
                              ),
                          ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // === SECTION: [SEC-06-PREVIEW] SOLID PREVIEW ===
  // --- SUBSECTION: [TAG:DECORATIVE_STUDIO_PREVIEW] Orbit control and solid preview painter ---
  Widget _build3dPreview(BuildContext context) {
    final mesh = ArchitectDecorativeGeometry.buildLocalMesh(_element);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleUpdate: (details) {
        setState(() {
          if (details.pointerCount == 1) {
            _yaw += details.focalPointDelta.dx * 0.012;
            _pitch = (_pitch + details.focalPointDelta.dy * 0.012).clamp(
              -1.4,
              1.4,
            );
          } else {
            _zoom = (_zoom * (details.scale > 1 ? 1.02 : 0.98)).clamp(0.4, 3.5);
          }
        });
      },
      child: CustomPaint(
        painter: _Decorative3dPreviewPainter(
          mesh: mesh,
          element: _element,
          yaw: _yaw,
          pitch: _pitch,
          zoom: _zoom,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _Decorative3dPreviewPainter extends CustomPainter {
  final List<Triangle3D> mesh;
  final ArchitectDecorativeElement element;
  final double yaw;
  final double pitch;
  final double zoom;

  const _Decorative3dPreviewPainter({
    required this.mesh,
    required this.element,
    required this.yaw,
    required this.pitch,
    required this.zoom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (mesh.isEmpty) return;
    final center = Vector3(
      element.spanLength / 2,
      element.depth / 2,
      element.height / 2,
    );
    final maxDim = math.max(
      math.max(element.spanLength, element.height),
      element.depth,
    );
    final scale =
        (math.min(size.width, size.height) * 0.58 * zoom) /
        math.max(maxDim, 0.05);
    final screenCenter = Offset(size.width / 2, size.height / 2);

    final cosY = math.cos(yaw), sinY = math.sin(yaw);
    final cosP = math.cos(pitch), sinP = math.sin(pitch);

    Vector3 rotate(Vector3 p) {
      final d = p - center;
      final rx = d.x * cosY - d.y * sinY;
      final ry = d.x * sinY + d.y * cosY;
      final rz = d.z;
      final py = ry * cosP - rz * sinP;
      final pz = ry * sinP + rz * cosP;
      return Vector3(rx, py, pz);
    }

    Offset project(Vector3 r) =>
        Offset(screenCenter.dx + r.x * scale, screenCenter.dy - r.z * scale);

    final baseColor = element.effectiveColor;
    final lightDir = Vector3(0.4, -0.7, 0.6).normalized();

    final faces = <({double depth, Path path, Color color})>[];
    for (final tri in mesh) {
      final v0 = rotate(tri.v0), v1 = rotate(tri.v1), v2 = rotate(tri.v2);
      final normal = (v1 - v0).cross(v2 - v0);
      if (normal.lengthSquared <= 1e-12) continue;
      final nUnit = normal.normalized();
      final intensity = (0.55 + 0.45 * nUnit.dot(lightDir).abs()).clamp(
        0.35,
        1.0,
      );
      final faceColor = Color.fromARGB(
        255,
        ((baseColor.r * 255.0) * intensity).round().clamp(0, 255),
        ((baseColor.g * 255.0) * intensity).round().clamp(0, 255),
        ((baseColor.b * 255.0) * intensity).round().clamp(0, 255),
      );
      final p0 = project(v0), p1 = project(v1), p2 = project(v2);
      final path = Path()..addPolygon([p0, p1, p2], true);
      faces.add((
        depth: (v0.y + v1.y + v2.y) / 3.0,
        path: path,
        color: faceColor,
      ));
    }

    // Painter's algorithm back-to-front
    faces.sort((a, b) => b.depth.compareTo(a.depth));
    final edgePaint = Paint()
      ..color = const Color(0x331E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (final f in faces) {
      canvas.drawPath(f.path, Paint()..color = f.color);
      canvas.drawPath(f.path, edgePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Decorative3dPreviewPainter oldDelegate) => true;
}
