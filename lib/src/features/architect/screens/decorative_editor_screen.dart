// === SECTION: 3D DECORATIVE DETAIL STUDIO SCREEN ===
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../dxf_3d_viewer/models/mesh_3d.dart';
import '../models/architect_project.dart';
import '../models/architect_contour.dart';
import '../rendering/architect_offset_grip.dart';
import '../rendering/architect_snap_helper.dart';
import '../services/architect_decorative_geometry.dart';
import '../services/architect_decorative_library_service.dart';
import '../services/architect_polygon_geometry.dart';
import '../services/architect_polygon_editor.dart';
import '../services/architect_polygon_displacement.dart';
import '../services/architect_chamfer_fillet.dart';
import '../widgets/architect_chamfer_fillet_dialog.dart';
import '../widgets/architect_decorative_bar.dart';
import '../widgets/architect_dialog.dart';
import '../widgets/architect_numeric_keypad.dart';
import '../widgets/architect_transform_point_input.dart';
import '../widgets/architect_wall_drafting_panel.dart';

enum _OpeningShape { polygon, rectangle, clear }

enum _ContourAction {
  move,
  pull,
  extend,
  removePoint,
  deleteOpening,
}

class DecorativeEditorScreen extends StatefulWidget {
  final ArchitectDecorativeElement? initialElement;
  final ArchitectUnit unit;
  final int decimals;
  final bool startsInSection;
  final bool editingPlacedElement;
  final double handleLength;

  const DecorativeEditorScreen({
    super.key,
    this.initialElement,
    this.unit = ArchitectUnit.centimeters,
    this.decimals = 1,
    this.startsInSection = false,
    this.editingPlacedElement = false,
    this.handleLength = ArchitectOffsetGrip.defaultLength,
  });

  @override
  State<DecorativeEditorScreen> createState() => _DecorativeEditorScreenState();
}

class _DecorativeEditorScreenState extends State<DecorativeEditorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late ArchitectDecorativeElement _element;
  late TextEditingController _nameController;
  ({bool front, _OpeningShape shape})? _opening;
  final _openingPoints = <Offset>[];
  Offset? _openingAim;
  bool _openingInvalid = false;
  final _contourEditor = ArchitectPolygonEditor();
  ArchitectPolygonEdgeMode _contourEdgeMode = ArchitectPolygonEdgeMode.pull;
  ({bool front, int ring, int? index, bool edge})? _selectedHandle;
  ({bool front, int ring, List<Offset> points})? _edgePreview;
  bool? _dragFront;
  Offset Function(Offset)? _dragToLocal;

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
        ArchitectDecorativeElement.standardCatalog().first;
    _nameController = TextEditingController(text: _element.name);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _promptDimension({
    required String title,
    required double currentMetres,
    required ValueChanged<double> onChanged,
    bool allowZero = false,
  }) async {
    double draft = widget.unit.toUnit(currentMetres);
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: SizedBox(
          width: 260,
          child: ArchitectWallDraftingPanel(
            length: draft,
            unit: widget.unit.symbol,
            decimals: widget.decimals,
            title: title,
            endLabel: ctx.l10n.save,
            keypadInitiallyOpen: true,
            showContinue: false,
            showDirection: false,
            minimumLength: allowZero ? 0.0 : 0.01,
            onLength: (v) => draft = v,
            onEnd: () => Navigator.pop(ctx, draft),
            onContinue: () {},
            onUnlock: () {},
            onCancel: () => Navigator.pop(ctx, null),
          ),
        ),
      ),
    );
    if (result != null && mounted) {
      final metres = widget.unit.fromUnit(result);
      if (allowZero || metres >= 0.005) {
        setState(() => onChanged(metres));
      }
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
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.cancel)),
      ],
    ),
  );

  String? _savedTemplateId;
  bool _saving = false;

  Future<ArchitectDecorativeElement?> _saveToLibrary({bool? asNew}) async {
    if (_saving) return null;
    _saving = true;
    try {
      final library = ArchitectDecorativeLibraryService.instance;
      await library.init();
      if (!mounted) return null;
      final template = library.customTemplates.where((item) =>
        item.id == (_savedTemplateId ?? _element.id) ||
        (_savedTemplateId == null && item.id == _element.presetId),
      ).firstOrNull;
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
    if (_saving) return;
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
      initialText: unit.toUnit(drag.distance.abs()).toStringAsFixed(widget.decimals),
      decimals: widget.decimals,
      min: 0,
      validate: (value) {
        final points = drag.atDistance(unit.fromUnit(value) * drag.distance.sign);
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
      final next = drag.atDistance(unit.fromUnit(value) * drag.distance.sign);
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
          ? ArchitectChamferFillet.polygonFillet(points, vertexIndex: index, radius: value)
          : ArchitectChamferFillet.polygonChamfer(points, vertexIndex: index, distance: value);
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final templates = ArchitectDecorativeLibraryService.instance
        .getAllTemplates();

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
            onPressed: _saveToLibrary,
            icon: const AppIcon(AppIconId.bookmarkAdd),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              key: const ValueKey('decorative-studio-apply'),
              onPressed: _opening == null ? _applyAndClose : null,
              icon: const AppIcon(AppIconId.confirm, size: 18),
              label: Text(l.save),
            ),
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
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final preset in templates)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            selected: (_savedTemplateId ?? _element.id) == preset.id,
                            label: Text(preset.localizedPresetName(l)),
                            onSelected: (_) {
                              setState(() {
                                _savedTemplateId = preset.id;
                                _element = _element.copyWith(
                                  presetId: preset.presetId,
                                  frontRotation: preset.frontRotation,
                                  frontMirrored: preset.frontMirrored,
                                  projectionTransform: preset.projectionTransform,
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
                                  clearCustomColor: preset.customColor == null,
                                );
                                _selectedHandle = null;
                                _cancelOpening();
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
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
                      PopupMenuButton<ArchitectDecorativeMaterial>(
                        onSelected: (m) => setState(
                          () => _element = _element.copyWith(material: m),
                        ),
                        itemBuilder: (_) => [
                          for (final m in ArchitectDecorativeMaterial.values)
                            PopupMenuItem(
                              value: m,
                              child: Text(m.localizedLabel(l)),
                            ),
                        ],
                        child: Chip(
                          label: Text(_element.material.localizedLabel(l)),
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

  Widget _build2dViewEditor({required bool isFront}) {
    final l = context.l10n;
    final maxX = isFront ? _element.spanLength : _element.depth;
    final maxY = _element.height;
    final outer = isFront ? _element.frontPolygon : _element.sidePolygon;
    final holes = isFront ? _element.frontHoles : _element.sideHoles;
    final rings = [outer, ...holes];
    final opening = _opening?.front == isFront ? _opening!.shape : null;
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

    ArchitectDecorativeElement withRing(int which, List<Offset> next) =>
        which == 0
        ? (isFront
              ? _element.copyWith(frontPolygon: next)
              : _element.copyWith(sidePolygon: next))
        : withHoles([
            for (final (i, hole) in holes.indexed) i + 1 == which ? next : hole,
          ]);

    // Legacy clipped openings can still be selected and repaired. Every new or
    // edited opening goes through the same contour validation as Cut Opening.
    bool fits(int which, List<Offset> points) {
      if (!points.every(
        (p) =>
            p.dx >= -1e-8 &&
            p.dx <= maxX + 1e-8 &&
            p.dy >= -1e-8 &&
            p.dy <= maxY + 1e-8,
      )) {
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

    void addOpening(List<Offset> points) {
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

    List<Offset> rectangle(Offset first, Offset second) {
      final r = Rect.fromPoints(first, second);
      return [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    }

    void pickOpening(Offset point) {
      if (_openingPoints.isNotEmpty && opening == _OpeningShape.rectangle) {
        addOpening(rectangle(_openingPoints.first, point));
        return;
      }
      if (_openingPoints.length >= 3 && point == _openingPoints.first) {
        addOpening(_openingPoints);
        return;
      }
      if (_openingPoints.contains(point)) return;
      setState(() {
        _openingPoints.add(point);
        _openingAim = point;
        _openingInvalid = false;
      });
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const pad = 44.0;
        final availW = math.max(100.0, constraints.maxWidth - pad * 2);
        final availH = math.max(100.0, constraints.maxHeight - pad * 2 - 48);
        final scale = math.min(
          availW / math.max(maxX, 0.05),
          availH / math.max(maxY, 0.05),
        );
        final origin = Offset(
          (constraints.maxWidth - maxX * scale) / 2,
          pad + (availH + maxY * scale) / 2,
        );
        Offset toScreen(Offset p) =>
            origin + Offset(p.dx * scale, -p.dy * scale);
        Offset toLocal(Offset p) =>
            Offset((p.dx - origin.dx) / scale, (origin.dy - p.dy) / scale);
        Offset onGrid(Offset point) => Offset(
          ((point.dx / .005).round() * .005).clamp(0, maxX),
          ((point.dy / .005).round() * .005).clamp(0, maxY),
        );

        ArchitectSnapResult snapDirection(
          Offset raw,
          Iterable<Offset> anchors,
        ) {
          ArchitectSnapResult? best;
          var tolerance = 8.0 / scale;
          for (final anchor in anchors) {
            final delta = raw - anchor;
            final snap = ArchitectSnapHelper.snapDirection(
              anchor: anchor,
              delta: delta,
              scale: scale,
            );
            final gap = (snap.point - delta).distance;
            if (snap.isSnapped && gap < tolerance) {
              final snapped = anchor + snap.point;
              if (snapped.dx < 0 ||
                  snapped.dx > maxX ||
                  snapped.dy < 0 ||
                  snapped.dy > maxY) {
                continue;
              }
              tolerance = gap;
              best = ArchitectSnapResult(
                point: snapped,
                isSnapped: true,
                snapLabel: snap.snapLabel,
                magneticGuides: snap.magneticGuides,
              );
            }
          }
          return best ??
              ArchitectSnapResult(point: onGrid(raw), isSnapped: true);
        }

        ArchitectSnapResult snapOpening(Offset raw, bool touch) {
          final first = _openingPoints.firstOrNull;
          if (opening == _OpeningShape.polygon &&
              _openingPoints.length >= 3 &&
              (raw - first!).distance * scale <= 12) {
            return ArchitectSnapResult(point: first, isSnapped: true);
          }
          return snapDirection(
            raw,
            {first, _openingPoints.lastOrNull}.nonNulls,
          );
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

        List<Offset> draft = const [];
        final aim = _openingAim;
        if (opening != null) {
          draft =
              opening == _OpeningShape.rectangle &&
                  _openingPoints.isNotEmpty &&
                  aim != null
              ? rectangle(_openingPoints.first, aim)
              : [
                  ..._openingPoints,
                  if (aim != null && aim != _openingPoints.lastOrNull) aim,
                ];
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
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
              onPanDown: opening != null
                  ? null
                  : (details) {
                      final hit = pickRing(details.localPosition);
                      if (hit != null &&
                          startHandle(hit, details.localPosition)) {
                        _dragFront = isFront;
                        _dragToLocal = toLocal;
                      }
                    },
              onPanStart: opening != null
                  ? null
                  : (_) {
                      final hit = int.tryParse(_contourEditor.elementId ?? '');
                      if (hit != null) {
                        setState(
                          () => select(
                            hit,
                            _contourEditor.index,
                            _contourEditor.edge,
                          ),
                        );
                      }
                    },
              onPanUpdate: opening != null
                  ? null
                  : (details) {
                      final hit = int.tryParse(_contourEditor.elementId ?? '');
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
                          toDragPoint(details.localPosition),
                          (point) => snapDirection(point, anchors),
                          6 / scale,
                        ),
                      );
                    },
              onPanEnd: opening != null ? null : (_) => endDrag(),
              onPanCancel: opening != null
                  ? null
                  : () => setState(() {
                      _contourEditor.cancel();
                      _dragFront = null;
                      _dragToLocal = null;
                    }),
              child: CustomPaint(
                painter: _Decorative2dStudioPainter(
                  element: previewRing != null && preview != null && !invalid
                      ? withRing(previewRing, preview)
                      : _element,
                  isFront: isFront,
                  invalid: invalid,
                  toScreen: toScreen,
                  grip: grip,
                  handles: opening != null
                      ? const []
                      : (previewRing == ring ? preview ?? contour : contour),
                  draft: draft,
                  guides: editing
                      ? _contourEditor.activeSnap?.magneticGuides ?? const []
                      : const [],
                ),
              ),
            ),
            if (opening != null)
              Positioned.fill(
                child: ArchitectTransformPointInput(
                  key: ValueKey('studio-opening-input-$opening'),
                  toModel: toLocal,
                  toScreen: toScreen,
                  snap: snapOpening,
                  onAim: (result) => setState(() => _openingAim = result.point),
                  onPick: (result) => pickOpening(result.point),
                  onNavigate: (_, _, _) {},
                  localizeSnap: (label) => label,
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
                        l.architectCutOpeningInvalid,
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
                                    child: Text(l.architectSheetCropRectangle),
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
                                key: ValueKey(fillet ? 'studio-fillet' : 'studio-chamfer'),
                                tooltip: label,
                                icon: AppIcon(icon),
                                onPressed: () => _finishCorners(
                                  points: contour,
                                  vertex: edge ? null : index,
                                  fillet: fillet,
                                  valid: (points) => fits(ring, points),
                                  apply: (points) => _element = withRing(ring, points),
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
                                        ArchitectPolygonEdgeMode.extendCatheti,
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
                                      () => _contourEdgeMode = switch (action) {
                                        _ContourAction.pull =>
                                          ArchitectPolygonEdgeMode.pull,
                                        _ContourAction.extend =>
                                          ArchitectPolygonEdgeMode
                                              .extendCatheti,
                                        _ => ArchitectPolygonEdgeMode.move,
                                      },
                                    );
                                }
                              },
                            ),
                          ]
                        : [
                            Tooltip(
                              message: opening == _OpeningShape.polygon
                                  ? l.architectCutOpeningHint
                                  : l.architectMaskRectangleHint,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(Icons.help_outline),
                              ),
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
                            if (opening == _OpeningShape.polygon)
                              IconButton(
                                key: const ValueKey('studio-opening-finish'),
                                tooltip: l.architectDimensionFinish,
                                onPressed: _openingPoints.length < 3
                                    ? null
                                    : () => addOpening(_openingPoints),
                                icon: const AppIcon(AppIconId.confirm),
                              ),
                            IconButton(
                              tooltip: l.cancel,
                              onPressed: () => setState(_cancelOpening),
                              icon: const AppIcon(AppIconId.close),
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

class _Decorative2dStudioPainter extends CustomPainter {
  final ArchitectDecorativeElement element;
  final bool isFront;
  final bool invalid;
  final Offset Function(Offset) toScreen;
  final ArchitectOffsetGrip? grip;
  final List<Offset> handles;
  final List<Offset> draft;
  final List<(Offset, Offset)> guides;

  const _Decorative2dStudioPainter({
    required this.element,
    required this.isFront,
    required this.invalid,
    required this.toScreen,
    required this.grip,
    required this.handles,
    required this.draft,
    required this.guides,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxX = isFront ? element.spanLength : element.depth;
    final maxY = element.height;
    final boxRect = Rect.fromPoints(
      toScreen(Offset(0, maxY)),
      toScreen(Offset(maxX, 0)),
    );

    // Draw background grid box
    canvas.drawRect(boxRect, Paint()..color = const Color(0xFFF8FAFC));
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0;
    for (var i = 1; i < 4; i++) {
      final gx = boxRect.left + boxRect.width * (i / 4);
      final gy = boxRect.top + boxRect.height * (i / 4);
      canvas.drawLine(
        Offset(gx, boxRect.top),
        Offset(gx, boxRect.bottom),
        gridPaint,
      );
      canvas.drawLine(
        Offset(boxRect.left, gy),
        Offset(boxRect.right, gy),
        gridPaint,
      );
    }
    canvas.drawRect(
      boxRect,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final path = isFront
        ? ArchitectDecorativeGeometry.frontPath(element)
        : ArchitectDecorativeGeometry.sidePath(element);

    // Transform local (0..maxX, 0..maxY) path to screen
    final p0 = toScreen(Offset.zero);
    final px = toScreen(const Offset(1, 0)) - p0;
    final py = toScreen(const Offset(0, 1)) - p0;
    final m = Matrix4.identity()
      ..setEntry(0, 0, px.dx)
      ..setEntry(1, 0, px.dy)
      ..setEntry(0, 1, py.dx)
      ..setEntry(1, 1, py.dy)
      ..setEntry(0, 3, p0.dx)
      ..setEntry(1, 3, p0.dy);
    final screenPath = path.transform(m.storage);

    canvas.drawPath(screenPath, Paint()..color = const Color(0x3300838F));
    canvas.drawPath(
      screenPath,
      Paint()
        ..color = invalid ? const Color(0xFFD32F2F) : const Color(0xFF006064)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Draw draggable vertices & midpoint add handles
    for (var i = 0; i < handles.length; i++) {
      final a = handles[i];
      final b = handles[(i + 1) % handles.length];
      final mid = toScreen((a + b) / 2);
      canvas.drawCircle(mid, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        mid,
        4.5,
        Paint()
          ..color = const Color(0xFF00ACC1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    for (final pt in handles) {
      final s = toScreen(pt);
      canvas.drawCircle(s, 7.0, Paint()..color = const Color(0xFF00838F));
      canvas.drawCircle(
        s,
        7.0,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
    grip?.paint(canvas);

    final guidePaint = Paint()
      ..color = const Color(0xB000838F)
      ..strokeWidth = 1;
    for (final (a, b) in guides) {
      canvas.drawLine(toScreen(a), toScreen(b), guidePaint);
    }
    if (draft.isNotEmpty) {
      final points = draft.map(toScreen).toList();
      final path = Path()..addPolygon(points, points.length > 2);
      if (points.length > 2) {
        canvas.drawPath(path, Paint()..color = const Color(0x2200838F));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF00838F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      for (final point in points) {
        canvas.drawCircle(point, 3, Paint()..color = const Color(0xFF00838F));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Decorative2dStudioPainter oldDelegate) => true;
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
