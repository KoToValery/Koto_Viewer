import 'package:kotoview/src/core/icons/app_icon.dart';
import '../services/architect_selection_candidates.dart';
import 'architect_candidate_picker.dart';
import 'architect_roof_pitch_editor.dart';
import 'architect_downpipe_handle.dart';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import '../rendering/architect_offset_grip.dart';
import '../screens/decorative_editor_screen.dart';
import '../services/architect_ceiling_geometry.dart';
import '../services/architect_command_controller.dart';
import '../services/architect_element_tool.dart';
import '../services/architect_stair_rules.dart';
import '../services/architect_projection_editing.dart';
import '../services/architect_projection_snap.dart';
import 'architect_ceiling_properties_dialog.dart';
import 'architect_element_properties_dialog.dart';
import 'architect_properties_shell.dart';
import 'architect_dialog.dart';
import 'architect_decorative_transform.dart';
import 'architect_opening_dimensions.dart';
import 'architect_selection_action_bar.dart';
import 'architect_draft_action_button.dart';
import 'architect_pad_elevation_fields.dart';
import '../services/architect_landscape_tool.dart';
import 'architect_roof_layers_dialog.dart';
import 'architect_slab_layers_dialog.dart';
import 'architect_stair_properties_dialog.dart';
import 'architect_wall_drafting_panel.dart';

// ============================================================================
// MASTER ARCHITECT PROJECTION EDITOR LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_projection_editor.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-WIDGET]  [TAG:ARCH_EDITOR_WIDGET] Declarations: `navigateArchitectProjection`, `ArchitectProjectionEdi
// [SEC-02-STATE]   [TAG:ARCH_EDITOR_STATE] `_ProjectionEditorState` state fields (28 fields: `_candidates`, `_c
// [SEC-03-CORE]    [TAG:ARCH_EDITOR_CORE_LOGIC] Core Operations & Helpers: `label`, `apply`, `didUpdateWidget`, `upd
//   ↳ [SUB]        [TAG:ARCH_PROJECTION_MOVE_PREVIEW] Confirmed wall and roof movement
// [SEC-04-CORE]    [TAG:ARCH_EDITOR_PROPERTIES] Core Operations & Helpers: `properties`, `moveNumber` (2 methods)
// [SEC-05-CORE]    [TAG:ARCH_EDITOR_CONTEXT_MENU] Profile grips and context actions
// [SEC-06-HITS]    [TAG:ARCH_EDITOR_HIT_TESTING] Hit Testing & Candidate Picking: `_pickDrawingOverlay` (1 methods)
// [SEC-07-BUILD]   [TAG:ARCH_EDITOR_BUILD_LAYOUT] Selection actions, opening dimensions and candidate preview
// [SEC-08-WIDGET]  [TAG:ARCH_EDITOR_WIDGET_2] Profile grip geometry, selection painter and numeric dialog
// ============================================================================


// === SECTION: [SEC-01-WIDGET] WIDGET DECLARATIONS & PUBLIC API ===
// --- SUBSECTION: [TAG:ARCH_EDITOR_WIDGET] Declarations: `navigateArchitectProjection`, `ArchitectProjectionEditor` ---
void navigateArchitectProjection(
  TransformationController transform,
  Offset delta,
  double factor,
  Offset focal,
) {
  final current = transform.value.getMaxScaleOnAxis();
  final next = (current * factor).clamp(.25, 20.0);
  final f = next / current;
  final change = Matrix4.diagonal3Values(f, f, 1)
    ..setEntry(0, 3, delta.dx + focal.dx * (1 - f))
    ..setEntry(1, 3, delta.dy + focal.dy * (1 - f));
  transform.value = change * transform.value;
}

Future<bool> promptToLiftSectionRoof(
  BuildContext context,
  ArchitectCommandController controller,
  String roofId,
) async {
  final project = controller.project;
  final value = await showDialog<double>(
    context: context,
    builder: (_) => _ProjectionNumberDialog(
      title: context.l10n.architectRoofMoveVerticalAction,
      value: 0,
      unit: project.units.symbol,
      decimals: project.distanceDecimals,
      signed: true,
    ),
  );
  if (!context.mounted ||
      !identical(controller.project, project) ||
      value == null ||
      value == 0) {
    return false;
  }
  try {
    controller.commit(
      ArchitectProjectionEditing.move(
        project,
        roofId,
        Offset(0, project.units.fromUnit(value)),
        const Offset(1, 0),
        elevation: false,
      ),
    );
    return true;
  } catch (error) {
    if (error is! ArgumentError && error is! StateError) rethrow;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(context.l10n.architectProjectionInvalid)),
    );
    return false;
  }
}

/// Edits real model elements from either projection. Camera, drawings and model
/// coordinates stay separate. Structural moves use a confirmed preview.
class ArchitectProjectionEditor extends StatefulWidget {
  final ValueChanged<ArchitectProject?>? onPropertiesPreview;
  final ArchitectCommandController controller;
  final Map<String, Path> paths;
  final Map<String, Path> roofProfiles;
  final Iterable<(String, Path)> wallLayers;
  final Offset origin, right;
  final bool elevation;
  final Offset Function(Offset) toView, toScreen;
  final void Function(Offset, double, Offset)? onNavigate;
  final ValueChanged<Offset>? onMissTap;
  final String? Function(Offset)? hitDrawingOverlay;
  final void Function(String, Offset, {required bool contextMenu})?
      onPickDrawingOverlay;
  final Future<void> Function(
    ArchitectDecorativeElement element,
    String storeyId,
  )?
  onOpenDecorativeStudio;
  final double scale;
  final String? initialSelection;
  final double handleLength;
  final bool geometryLoading;
  const ArchitectProjectionEditor({
    super.key,
    this.onPropertiesPreview,
    required this.controller,
    required this.paths,
    this.roofProfiles = const {},
    this.wallLayers = const [],
    required this.origin,
    required this.right,
    required this.elevation,
    required this.toView,
    required this.toScreen,
    required this.scale,
    this.onNavigate,
    this.onMissTap,
    this.hitDrawingOverlay,
    this.onPickDrawingOverlay,
    this.onOpenDecorativeStudio,
    this.initialSelection,
    this.handleLength = ArchitectOffsetGrip.defaultLength,
    this.geometryLoading = false,
  });
  @override
  State<ArchitectProjectionEditor> createState() => _ProjectionEditorState();
}

// === SECTION: [SEC-02-STATE] PROJECTIONEDITORSTATE STATE & FIELDS ===
// --- SUBSECTION: [TAG:ARCH_EDITOR_STATE] `_ProjectionEditorState` state fields (28 fields: `_candidates`, `_candidateProject`, `_candidateScreenOrigin`, `_touchInput`, `_pendingSelection`) ---
class _ProjectionEditorState extends State<ArchitectProjectionEditor> {
  ArchitectSelectionCandidates? _candidates;
  ArchitectProject? _candidateProject;
  Offset? _candidateScreenOrigin;
  bool _touchInput = false;
  String? _pendingSelection;

// === SECTION: [SEC-03-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_EDITOR_CORE_LOGIC] Core Operations & Helpers: `label`, `apply`, `didUpdateWidget`, `updateDrag` (10 methods) ---
  @override
  void initState() {
    super.initState();
    _pendingSelection = widget.initialSelection;
    _selectPending();
  }

  void _selectPending() {
    final pending = _pendingSelection;
    if (pending == null) return;
    if (ArchitectProjectionEditing.find(project, pending) == null) {
      _pendingSelection = null;
    } else if (widget.paths.containsKey(pending)) {
      _setSelection(pending);
      _pendingSelection = null;
    }
  }

  void _chooseCandidate(int index) {
    final session = _candidates;
    if (session == null) return;
    setState(() => _candidates = session.at(index));
  }

  void _confirmCandidate() {
    final session = _candidates;
    if (session == null) return;
    setState(() {
      _candidates = null;
      _setSelection(session.current);
      _pipeSelectionRevision++;
      error = null;
    });
  }

  String? id;
  Offset? dragStart;
  Offset delta = Offset.zero;
  double lastScale = 1;
  bool roofSnapEnabled = true;
  bool pitchEditing = false;
  ArchitectProjectionSnap? pitchSnap;
  ArchitectProjectionSnap? dragSnap;
  Offset? snapContact;
  Path? dragPath;
  final _pointers = <int>{};
  Offset? _pointerDownView;
  String? _pointerDownHit;
  String? error;
  Timer? _errorTimer;
  Timer? _contextHold;
  Offset? _contextDown;
  int _pipeSelectionRevision = 0;
  bool? _stretchingIsLeft;
  ArchitectProject? _moveSource;
  bool _pointerDownMoveGrip = false;
  Offset _dragInitialDelta = Offset.zero;
  double _selectionHudHeight = 0;
  final measureRects = <ArchitectOpeningMeasure, Rect>{};
  void updateDrag(Offset point) {
    final raw = point - dragStart!;
    if (_stretchingIsLeft != null) {
      delta = Offset(raw.dx, 0);
      snapContact = null;
      return;
    }
    final allowHorizontal = widget.elevation || selected?.isDecorative == true;
    delta = _dragInitialDelta + Offset(allowHorizontal ? raw.dx : 0, raw.dy);
    final snap = roofSnapEnabled || selected?.isDecorative == true
        ? dragSnap?.resolve(
            delta,
            10 / widget.scale,
            horizontal: allowHorizontal,
          )
        : null;
    snapContact = snap?.contact;
    delta = snap?.delta ?? delta;
  }

  ArchitectProject get project => widget.controller.project;
  ArchitectProjectedElement? get selected =>
      id == null ? null : ArchitectProjectionEditing.find(project, id!);
  bool _needsMoveCommand(ArchitectProjectedElement? ref) =>
      ref?.kind == ArchitectProjectionKind.wall ||
      ref?.kind == ArchitectProjectionKind.roof;

  bool get _hasMovePreview => _moveSource != null;

  // --- SUBSECTION: [TAG:ARCH_PROJECTION_MOVE_PREVIEW] Confirmed wall and roof movement ---
  void _setSelection(String? next) {
    if (id == next) return;
    if (_hasMovePreview) _resetMovePreview();
    id = next;
  }

  void _resetMovePreview() {
    _moveSource = null;
    _pointerDownMoveGrip = false;
    dragStart = null;
    dragPath = null;
    dragSnap = null;
    snapContact = null;
    delta = Offset.zero;
  }

  void _startMovePreview() {
    final ref = selected;
    if (ref == null || !_needsMoveCommand(ref)) return;
    setState(() {
      _resetMovePreview();
      _moveSource = project;
      _prepareDrag(ref);
    });
  }

  void _prepareDrag(ArchitectProjectedElement ref) {
    dragSnap = switch (ref.kind) {
      ArchitectProjectionKind.roof => ArchitectProjectionSnap(
        project,
        widget.paths,
        ref.id,
        roofProfiles: widget.roofProfiles,
      ),
      _ when ref.isDecorative && _stretchingIsLeft == null =>
        ArchitectProjectionSnap.decorative(
          project,
          widget.paths,
          ref.id,
          wallLayers: widget.wallLayers,
        ),
      _ => null,
    };
    var outline = widget.paths[ref.id];
    for (final member in dragSnap?.movingIds ?? const <String>{}) {
      if (member == ref.id) continue;
      final path = widget.paths[member];
      if (outline != null && path != null) {
        outline = Path.combine(PathOperation.union, outline, path);
      }
    }
    dragPath = outline;
  }

  void _cancelGripDrag() {
    if (dragStart != null) delta = _dragInitialDelta;
    dragStart = null;
    _pointerDownMoveGrip = false;
    snapContact = null;
  }

  void _confirmMovePreview() {
    final target = id;
    if (target == null ||
        !identical(_moveSource, project) ||
        dragStart != null ||
        delta.distance <= .0001) {
      return;
    }
    if (apply(
      () => ArchitectProjectionEditing.move(
        project,
        target,
        delta,
        widget.right,
        elevation: widget.elevation,
      ),
    )) {
      setState(_resetMovePreview);
    }
  }

  List<ArchitectOpeningMeasure> get measures => id == null
      ? []
      : ArchitectProjectionEditing.measures(
          project,
          id!,
          widget.origin,
          widget.right,
          visible: widget.paths.keys.toSet(),
          elementPath: widget.paths[id!],
        );

  @override
  void didUpdateWidget(covariant ArchitectProjectionEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hasMovePreview && !identical(_moveSource, project)) {
      _resetMovePreview();
    }
    if (_candidates != null &&
        (!identical(_candidateProject, project) ||
            oldWidget.scale != widget.scale ||
            oldWidget.origin != widget.origin ||
            oldWidget.right != widget.right ||
            oldWidget.elevation != widget.elevation ||
            _candidateScreenOrigin != widget.toScreen(Offset.zero) ||
            _candidates!.ids.any((id) => !widget.paths.containsKey(id)))) {
      _candidates = null;
    }
    if (id != null &&
        (selected == null ||
            (!widget.geometryLoading && !widget.paths.containsKey(id)))) {
      _setSelection(null);
      pitchEditing = false;
      delta = Offset.zero;
      _errorTimer?.cancel();
      error = null;
    }
    if (oldWidget.initialSelection != widget.initialSelection) {
      _pendingSelection = widget.initialSelection;
    }
    _selectPending();
  }

  @override
  void dispose() {
    _errorTimer?.cancel();
    _contextHold?.cancel();
    super.dispose();
  }

  bool apply(ArchitectProject Function() operation) {
    try {
      final next = operation();
      widget.controller.commit(next);
      if (mounted) {
        _errorTimer?.cancel();
        setState(() => error = null);
      }
      return true;
    } on ArgumentError {
      if (mounted) {
        _errorTimer?.cancel();
        setState(() => error = context.l10n.architectProjectionInvalid);
        _errorTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) setState(() => error = null);
        });
      }
      return false;
    } on StateError {
      if (mounted) {
        _errorTimer?.cancel();
        setState(() => error = context.l10n.architectProjectionInvalid);
        _errorTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) setState(() => error = null);
        });
      }
      return false;
    }
  }

  String label(ArchitectOpeningDistance kind) {
    final ref = selected;
    if (ref?.isCeiling == true) {
      final ceiling = ref!.storey.ceilings
          .where((c) => c.id == ref.id)
          .firstOrNull;
      final overhead = ceiling == null
          ? null
          : ArchitectCeilingGeometry.resolveOverheadSupport(
              project,
              ref.storey,
              ceiling,
            );
      return switch (kind) {
        ArchitectOpeningDistance.sill =>
          context.l10n.architectCeilingSectionToFloor,
        ArchitectOpeningDistance.head =>
          overhead?.support == CeilingOverheadSupport.roof
              ? context.l10n.architectCeilingSectionToRoof
              : context.l10n.architectCeilingSectionToUpper,
        ArchitectOpeningDistance.left => context.l10n.architectProjectionLeft,
        ArchitectOpeningDistance.right => context.l10n.architectProjectionRight,
      };
    }
    return switch (kind) {
      ArchitectOpeningDistance.left => context.l10n.architectProjectionLeft,
      ArchitectOpeningDistance.right => context.l10n.architectProjectionRight,
      ArchitectOpeningDistance.sill => context.l10n.architectPropertySill,
      ArchitectOpeningDistance.head => context.l10n.architectProjectionHead,
    };
  }
  Future<double?> number(String title, double value, {bool signed = false}) =>
      showDialog<double>(
        context: context,
        builder: (_) => _ProjectionNumberDialog(
          title: title,
          value: project.units.toUnit(value),
          unit: project.units.symbol,
          decimals: project.distanceDecimals,
          signed: signed,
        ),
      );
  Future<void> editDistance(ArchitectOpeningMeasure measure) async {
    final target = id;
    final value = await number(label(measure.kind), measure.value);
    if (value == null || !mounted || target == null) return;
    // Recompute the reference after the dialog; never apply a stale neighbour.
    final fresh = measures.where((m) => m.kind == measure.kind).firstOrNull;
    if (fresh != null) {
      apply(
        () => ArchitectProjectionEditing.distance(
          project,
          target,
          fresh,
          project.units.fromUnit(value),
          widget.right,
        ),
      );
    }
  }

// === SECTION: [SEC-04-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_EDITOR_PROPERTIES] Core Operations & Helpers: `properties`, `moveNumber` (2 methods) ---
  Future<void> moveNumber(bool horizontal) async {
    if (_candidates != null) setState(() => _candidates = null);
    final target = id;
    final source = project;
    final staging = _hasMovePreview;
    final value = await number(
      horizontal
          ? context.l10n.architectProjectionHorizontal
          : context.l10n.architectRoofMoveVerticalAction,
      staging ? (horizontal ? delta.dx : delta.dy) : 0,
      signed: true,
    );
    if (value == null ||
        !mounted ||
        target == null ||
        id != target ||
        !identical(project, source)) {
      return;
    }
    final metres = project.units.fromUnit(value);
    if (staging) {
      if (!_hasMovePreview) return;
      setState(() {
        delta = horizontal
            ? Offset(metres, delta.dy)
            : Offset(delta.dx, metres);
        snapContact = null;
      });
      return;
    }
    if (metres == 0) return;
    apply(
      () => ArchitectProjectionEditing.move(
        project,
        target,
        horizontal ? Offset(metres, 0) : Offset(0, metres),
        widget.right,
        elevation: widget.elevation,
      ),
    );
  }

  Future<void> properties() async {
    if (_candidates != null) setState(() => _candidates = null);
    final ref = selected;
    if (ref == null) return;
    final document = project;
    if (ref.isDecorative) {
      final element = ref.storey.decorativeElements.firstWhere(
        (decor) => decor.id == ref.id,
      );
      final openStudio = widget.onOpenDecorativeStudio;
      if (openStudio != null) {
        await openStudio(element, ref.storey.id);
        return;
      }
      final updated = await Navigator.of(context)
          .push<ArchitectDecorativeElement>(
            MaterialPageRoute(
              builder: (_) => DecorativeEditorScreen(
                initialElement: element,
                unit: document.units,
                decimals: document.distanceDecimals,
                startsInSection: !widget.elevation,
                editingPlacedElement: true,
                handleLength: widget.handleLength,
                project: document,
                storey: ref.storey,
                onDeletePlacedElement: () =>
                    mounted &&
                    identical(project, document) &&
                    _deleteDecorative(ref),
              ),
            ),
          );
      if (mounted && identical(project, document) && updated != null) {
        apply(
          () => UpdateArchitectDecorativeElement(
            storeyId: ref.storey.id,
            element: updated,
          ).apply(project),
        );
      }
      return;
    }
    if (ref.kind == ArchitectProjectionKind.terrainPad) {
      final hit = ArchitectLandscapeTool.flatPadOf(document, ref.id)!;
      var elevation = hit.pad.elevation;
      final corrected = await showArchitectProperties<double>(
        context: context,
        builder: (_) => StatefulBuilder(
          builder: (context, update) => architectAlertDialog(
            key: const ValueKey('architect-terrain-properties'),
            title: Text(context.l10n.architectTerrainModePad),
            content: ArchitectPadElevationFields(
              unit: terrainElevationUnit(document.units, document.levelUnits),
              datum: ArchitectLandscapeTool.terrainDatumFor(document, hit.state),
              elevation: elevation,
              onChanged: (value) => update(() => elevation = value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.cancel),
              ),
              FilledButton(
                onPressed: elevation == hit.pad.elevation
                    ? null
                    : () => Navigator.pop(context, elevation),
                child: Text(context.l10n.applyAction),
              ),
            ],
          ),
        ),
      );
      if (mounted && identical(project, document) && id == ref.id && corrected != null) {
        apply(() => ArchitectLandscapeTool.setFlatPadElevation(project, ref.id, corrected));
      }
      return;
    }
    final local = project.copyWith(activeStoreyId: ref.storey.id);
    if (ref.kind == ArchitectProjectionKind.roof) {
      final roof = ref.storey.roofs.firstWhere((r) => r.id == ref.id);
      await showArchitectProperties<void>(
        context: context,
        builder: (_) => ArchitectRoofLayersDialog(
          isCurrent:()=>identical(document,project),          initialDrainage: roof.drainage,
          onPreview: (result) => widget.onPropertiesPreview?.call(
            widget.controller.prepare(
              UpdateArchitectRoofPlane(
                storeyId: ref.storey.id,
                roof: roof.copyWith(
                  assembly: result.assembly,
                  slopeDegrees: result.slopeDegrees,
                  eavesOverhang: result.eavesOverhang,
                  drainage: result.drainage,
                  eavesCut: result.eavesCut,
                  baseElevationOffset: result.baseElevationOffset,
                  attachToWalls: result.attachToWalls,
                  manualSupportDistance: result.manualSupportDistance,
                  clearManualSupportDistance:
                      result.manualSupportDistance == null,
                ),
              ).apply(document),
            ),
          ),
          project: project,
          roof: roof,
          initialAssembly: roof.assembly,
          initialSlopeDegrees: roof.slopeDegrees,
          initialEavesOverhang: roof.eavesOverhang,
          initialEavesCut: roof.eavesCut,
          initialBaseElevationOffset: roof.baseElevationOffset,
          initialAttachToWalls: roof.attachToWalls,
          initialManualSupportDistance: roof.manualSupportDistance,
          maxSupportDistance: roof.maxSlopeRun,
          onApply: (result) => apply(
            () => UpdateArchitectRoofPlane(
              storeyId: ref.storey.id,
              roof: roof.copyWith(
                drainage: result.drainage,
                assembly: result.assembly,
                slopeDegrees: result.slopeDegrees,
                eavesOverhang: result.eavesOverhang,
                eavesCut: result.eavesCut,
                baseElevationOffset: result.baseElevationOffset,
                attachToWalls: result.attachToWalls,
                manualSupportDistance: result.manualSupportDistance,
                clearManualSupportDistance:
                    result.manualSupportDistance == null,
              ),
            ).apply(project),
          ),
        ),
      );
      widget.onPropertiesPreview?.call(null);
      return;
    }
    if (ref.kind == ArchitectProjectionKind.stair) {
      final stair = ref.storey.stairs.firstWhere((s) => s.id == ref.id);
      await showArchitectProperties<void>(
        context: context,
        builder: (_) => ArchitectStairPropertiesDialog(
          isCurrent:()=>identical(document,project),          project: local,
          stair: stair,
          onPreview: (next) => widget.onPropertiesPreview?.call(
            widget.controller.prepare(
              PutArchitectStair(
                storeyId: ref.storey.id,
                stair: next,
              ).apply(document),
            ),
          ),
          onApply: (next) => apply(
            () => ArchitectModelCommand.replace(
              project,
              project.storeys
                  .firstWhere((s) => s.id == ref.storey.id)
                  .copyWith(
                    stairs: [
                      for (final s in ref.storey.stairs)
                        if (s.id == ref.id) next else s,
                    ],
                  ),
            ),
          ),
        ),
      );
      widget.onPropertiesPreview?.call(null);
      return;
    }
    if (ref.kind == ArchitectProjectionKind.slab) {
      await showArchitectProperties<void>(
        context: context,
        builder: (_) => ArchitectSlabLayersDialog(
          project: local,
          slab: ref.storey.slabs.firstWhere((s) => s.id == ref.id),
          isCurrent: () => identical(document, project),
          onPreview: (next) => widget.onPropertiesPreview?.call(
            widget.controller.prepare(
              next.copyWith(activeStoreyId: document.activeStoreyId),
            ),
          ),
          onApply: (next) => apply(
            () => next.copyWith(activeStoreyId: document.activeStoreyId),
          ),
        ),
      );
      widget.onPropertiesPreview?.call(null);
      return;
    }
    if (ref.kind == ArchitectProjectionKind.ceiling) {
      await showArchitectProperties<void>(
        context: context,
        builder: (_) => ArchitectCeilingPropertiesDialog(
          project: local,
          ceiling: ref.storey.ceilings.firstWhere((c) => c.id == ref.id),
          isCurrent: () => identical(document, project),
          onPreview: (next) => widget.onPropertiesPreview?.call(
            widget.controller.prepare(
              UpdateArchitectCeiling(
                storeyId: ref.storey.id,
                ceiling: next,
              ).apply(document),
            ),
          ),
          onApply: (next) => apply(
            () => UpdateArchitectCeiling(
              storeyId: ref.storey.id,
              ceiling: next,
            ).apply(document),
          ),
        ),
      );
      widget.onPropertiesPreview?.call(null);
      return;
    }
    await showArchitectProperties<void>(
      context: context,
      builder: (_) => ArchitectElementPropertiesDialog(
        project: local,
        elementIds: {ref.id},
        onApply: (_, _) => false,
        isCurrent: () => identical(document, project),
        prepare: (next) => widget.controller.prepare(
          next.copyWith(activeStoreyId: document.activeStoreyId),
        ),
        onPreview: widget.onPropertiesPreview,
        onApplyProject: (next) =>
            identical(document, project) &&
            apply(() => next.copyWith(activeStoreyId: document.activeStoreyId)),
      ),
    );
    widget.onPropertiesPreview?.call(null);
  }

// === SECTION: [SEC-05-CORE] CORE OPERATIONS & HELPERS ===
// --- SUBSECTION: [TAG:ARCH_EDITOR_CONTEXT_MENU] Profile grips and context actions ---
  void align(String side) {
    final target = id;
    if (target == null) return;
    apply(
      () => ArchitectProjectionEditing.align(
        project,
        target,
        side,
        widget.origin,
        widget.right,
        widget.paths.keys,
      ),
    );
  }

  bool? _hitDecorativeStretchHandle(Offset localPosition) {
    if (!widget.elevation) return null;
    final ref = selected;
    if (ref == null || !ref.isDecorative) return null;
    final path = widget.paths[ref.id];
    if (path == null) return null;
    final grips = _decorativeStretchGrips(
      path.getBounds(),
      widget.toScreen,
      widget.handleLength,
    );
    final leftDistance = (grips.first.point - localPosition).distanceSquared;
    final rightDistance = (grips.last.point - localPosition).distanceSquared;
    final left = leftDistance <= rightDistance;
    if ((left ? grips.first : grips.last).hit(localPosition)) return left;
    return null;
  }

  bool _hitDecorativeMoveHandle(Offset localPosition) {
    final ref = selected;
    if (ref == null || !ref.isDecorative) return false;
    final path = widget.paths[ref.id];
    if (path == null) return false;
    final grip = _decorativeMoveGrip(
      path.getBounds(),
      widget.toScreen,
      widget.handleLength,
    );
    return grip.hit(localPosition) ||
        Rect.fromPoints(
          grip.anchor,
          grip.point,
        ).inflate(6).contains(localPosition);
  }

  ArchitectOffsetGrip? _moveGrip(Size size) {
    final path = widget.paths[id];
    if (!_hasMovePreview || path == null) return null;
    final bounds = path.getBounds().shift(delta);
    final onScreen = Rect.fromPoints(
      widget.toScreen(bounds.topLeft),
      widget.toScreen(bounds.bottomRight),
    );
    if (!onScreen.inflate(1).overlaps(Offset.zero & size)) return null;
    final grip = _decorativeMoveGrip(
      bounds,
      widget.toScreen,
      widget.handleLength,
    );
    final hudHeight = _selectionHudHeight.clamp(64.0, double.infinity);
    final bottom = (size.height - hudHeight - 22).clamp(22.0, double.infinity);
    final point = Offset(
      grip.point.dx.clamp(22.0, (size.width - 22).clamp(22.0, double.infinity)),
      grip.point.dy.clamp(22.0, bottom),
    );
    return ArchitectOffsetGrip(grip.anchor, point - grip.anchor);
  }

  bool _deleteDecorative(ArchitectProjectedElement ref) {
    if (apply(
      () => DeleteArchitectDecorativeElement(
        storeyId: ref.storey.id,
        elementId: ref.id,
      ).apply(project),
    )) {
      setState(() {
        _setSelection(null);
        _candidates = null;
      });
      return true;
    }
    return false;
  }

  void _clearSelection() => setState(() {
    _setSelection(null);
    error = null;
    _candidates = null;
  });

  void _deleteSelected(ArchitectProjectedElement ref) {
    if (ref.isDecorative) {
      _deleteDecorative(ref);
      return;
    }
    if (apply(() {
      final ids = {ref.id};
      if (ref.kind == ArchitectProjectionKind.terrainPad) {
        return ArchitectLandscapeTool.deleteSelected(
          project: project,
          selectedIds: ids,
        );
      }
      return project.updateStorey(
        ArchitectElementTool.deleteElementsByIds(ref.storey, ids),
      );
    })) {
      _clearSelection();
    }
  }

  Future<void> _duplicateDecorative(ArchitectProjectedElement ref) async {
    final document = project;
    final value = await number(
      context.l10n.architectProjectionHorizontal,
      0,
      signed: true,
    );
    if (!mounted ||
        !identical(document, project) ||
        value == null ||
        value == 0) {
      return;
    }
    final source = ref.storey.decorativeElements.firstWhere(
      (d) => d.id == ref.id,
    );
    final copyId = ArchitectElementId.next('decor');
    final dx = document.units.fromUnit(value);
    if (apply(() {
      final withCopy = CreateArchitectDecorativeElement(
        storeyId: ref.storey.id,
        element: source.copyWith(id: copyId),
      ).apply(project);
      return ArchitectProjectionEditing.move(
        withCopy,
        copyId,
        Offset(dx, 0),
        widget.right,
        elevation: widget.elevation,
      );
    })) {
      setState(() => _pendingSelection = copyId);
    }
  }

  void startPitch() {
    if (_candidates != null) setState(() => _candidates = null);
    final ref = selected;
    if (ref?.kind != ArchitectProjectionKind.roof) return;
    setState(() {
      pitchSnap = ArchitectProjectionSnap(
        project,
        widget.paths,
        ref!.id,
        roofProfiles: widget.roofProfiles,
        sectionOrigin: widget.elevation ? null : widget.origin,
        sectionRight: widget.elevation ? null : widget.right,
      );
      pitchEditing = true;
    });
  }

  Future<void> contextMenu(Offset local, Offset global) async {
    final moveHit = _hitDecorativeMoveHandle(local);
    if (!moveHit && _pickDrawingOverlay(local, contextMenu: true)) return;
    if (_candidates != null) setState(() => _candidates = null);
    final hits = ArchitectProjectionEditing.pickAll(
      project,
      widget.paths,
      widget.toView(local),
      14 / widget.scale,
    );
    final hit = moveHit ||
            _hitDecorativeStretchHandle(local) != null ||
            (selected?.isDecorative == true && hits.contains(id))
        ? id
        : hits.firstOrNull;
    if (hit == null) return;
    setState(() {
      _setSelection(hit);
      error = null;
    });
    final ref = selected;
    final l = context.l10n;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final position = overlay.globalToLocal(global);
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          value: 'properties',
          child: AppMenuLabel(
            icon: AppIconId.properties,
            child: Text(ref?.isDecorative == true ? l.commandIconEdit : l.architectProperties),
          ),
        ),
        PopupMenuItem(
          value: 'move',
          child: AppMenuLabel(
            icon: AppIconId.move,
            child: Text(
              _needsMoveCommand(ref)
                  ? l.commandIconMove
                  : l.architectRoofMoveVerticalAction,
            ),
          ),
        ),
        if (ref?.isDecorative == true) ...[
          PopupMenuItem(
            value: 'rotate',
            child: AppMenuLabel(
              icon: AppIconId.rotate,
              child: Text(l.architectRadialRotate),
            ),
          ),
          PopupMenuItem(
            value: 'mirror',
            child: AppMenuLabel(
              icon: AppIconId.mirrorMove,
              child: Text(l.architectMirrorMove),
            ),
          ),
          PopupMenuItem(
            value: 'move-horizontal',
            child: AppMenuLabel(
              icon: AppIconId.move,
              child: Text(l.architectProjectionHorizontal),
            ),
          ),
          PopupMenuItem(
            value: 'duplicate',
            child: AppMenuLabel(
              icon: AppIconId.duplicate,
              child: Text(l.architectRadialDuplicate),
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: AppMenuLabel(icon: AppIconId.delete, child: Text(l.delete)),
          ),
        ],
        if (ref?.kind == ArchitectProjectionKind.roof)
          PopupMenuItem(
            value: 'pitch',
            child: AppMenuLabel(
              icon: AppIconId.measureAngle,
              child: Text(l.architectRoofPitchEdit),
            ),
          ),
      ],
    );
    if (!mounted || id != hit) return;
    switch (action) {
      case 'properties':
        await properties();
      case 'move':
        if (_needsMoveCommand(ref)) {
          _startMovePreview();
        } else {
          await moveNumber(false);
        }
      case 'move-horizontal':
        await moveNumber(true);
      case 'rotate':
      case 'mirror':
        await transformArchitectDecorative(
          context, widget.controller, hit, rotate: action == 'rotate',
          viewRight: widget.right,
        );
      case 'duplicate':
        if (ref != null) await _duplicateDecorative(ref);
      case 'delete':
        if (ref != null) _deleteDecorative(ref);
      case 'pitch':
        startPitch();
    }
  }

// === SECTION: [SEC-06-HITS] HIT TESTING & CANDIDATE PICKING ===
// --- SUBSECTION: [TAG:ARCH_EDITOR_HIT_TESTING] Hit Testing & Candidate Picking: `_pickDrawingOverlay` (1 methods) ---
  bool _pickDrawingOverlay(Offset local, {required bool contextMenu}) {
    final id = widget.hitDrawingOverlay?.call(local);
    final pick = widget.onPickDrawingOverlay;
    if (id == null || pick == null) return false;
    pick(id, local, contextMenu: contextMenu);
    return true;
  }

  // === SECTION: [SEC-07-BUILD] WIDGET BUILD & HUD LAYOUT ===
  // --- SUBSECTION: [TAG:ARCH_EDITOR_BUILD_LAYOUT] Selection actions, opening dimensions and candidate preview ---
  Widget _openingDimensions(ArchitectProjectedElement ref) {
    final door = ref.host?.doors.where((d) => d.id == ref.id).firstOrNull;
    final window = ref.host?.windows.where((w) => w.id == ref.id).firstOrNull;
    if (door == null && window == null) return const SizedBox.shrink();
    void update(String field, double value) {
      if (!mounted || id != ref.id) return;
      apply(
        () => ArchitectProjectionEditing.properties(project, ref.id, {
          field: value,
        }, const {}),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ArchitectOpeningDimensions(
          compact: true,
          isDoor: door != null,
          width: door?.width ?? window!.width,
          height: door?.height ?? window!.height,
          sill: door?.sillHeight ?? window!.sillHeight,
          onWidth: (value) => update('width', value),
          onHeight: (value) => update('height', value),
          onSill: (value) => update('sillHeight', value),
        ),
      ),
    );
  }

  Widget _selectionActions(
    BuildContext context,
    ArchitectProjectedElement ref,
  ) {
    final l = context.l10n;
    final compact = MediaQuery.sizeOf(context).width < 600;
    final colors = Theme.of(context).colorScheme;
    ArchitectSelectionAction action(
      String key,
      String label,
      AppIconId icon,
      VoidCallback callback, {
      Color? color,
      bool? isSelected,
    }) => ArchitectSelectionAction(
      id: key,
      label: label,
      icon: AppIcon(
        icon,
        size: 20,
        color: color ?? (compact ? colors.onSurface : Colors.white70),
      ),
      onPressed: callback,
      primary: true,
      isSelected: isSelected,
    );

    void flipOpening(String field, bool value) {
      apply(
        () => ArchitectProjectionEditing.properties(project, ref.id, const {}, {
          field: (!value).toString(),
        }),
      );
    }

    final door = ref.host?.doors.where((d) => d.id == ref.id).firstOrNull;
    final window = ref.host?.windows.where((w) => w.id == ref.id).firstOrNull;
    final canAlign =
        ref.hasFacadeClearances && widget.elevation && !ref.isCeiling;
    return ArchitectSelectionActionBar(
      count: 1,
      showCount: false,
      actions: [
        if (_needsMoveCommand(ref))
          action(
            'projection-move',
            l.commandIconMove,
            AppIconId.move,
            _startMovePreview,
          ),
        action(
          'projection-move-z',
          l.architectRoofMoveVerticalAction,
          AppIconId.swapVertical,
          () => moveNumber(false),
        ),
        if (widget.elevation || ref.isDecorative)
          action(
            'projection-move-x',
            l.architectProjectionHorizontal,
            AppIconId.swapHorizontal,
            () => moveNumber(true),
          ),
        action(
          'projection-properties',
          ref.isDecorative ? l.commandIconEdit : l.architectProperties,
          AppIconId.properties,
          properties,
        ),
        if (door != null) ...[
          action(
            'architect-door-flip-swing',
            l.architectDoorFlipSwing,
            AppIconId.swapVertical,
            () => flipOpening('openInward', door.openInward),
          ),
          action(
            'architect-door-flip-hinge',
            l.architectDoorFlipHinge,
            AppIconId.swapHorizontal,
            () => flipOpening('isHingeLeft', door.isHingeLeft),
          ),
        ],
        if (window != null)
          action(
            'architect-window-flip-side',
            l.architectWindowFlipSide,
            AppIconId.mirrorMove,
            () => flipOpening('isFlipped', window.isFlipped),
          ),
        if (ref.kind == ArchitectProjectionKind.roof) ...[
          action(
            'projection-roof-pitch',
            l.architectRoofPitchEdit,
            AppIconId.rotate,
            startPitch,
          ),
          action(
            'projection-roof-snap',
            roofSnapEnabled ? l.snapEnabledTooltip : l.snapDisabledTooltip,
            roofSnapEnabled ? AppIconId.grid : AppIconId.gridOff,
            () => setState(() => roofSnapEnabled = !roofSnapEnabled),
            isSelected: roofSnapEnabled,
          ),
        ],
        if (ref.isDecorative) ...[
          action(
            'projection-decor-rotate',
            l.architectRadialRotate,
            AppIconId.rotate,
            () => transformArchitectDecorative(
              context,
              widget.controller,
              ref.id,
              rotate: true,
              viewRight: widget.right,
            ),
          ),
          action(
            'projection-decor-mirror',
            l.architectMirrorMove,
            AppIconId.mirrorMove,
            () => transformArchitectDecorative(
              context,
              widget.controller,
              ref.id,
              rotate: false,
              viewRight: widget.right,
            ),
          ),
          action(
            'projection-decor-duplicate',
            l.architectRadialDuplicate,
            AppIconId.duplicate,
            () => _duplicateDecorative(ref),
          ),
        ],
        action(
          ref.isDecorative
              ? 'projection-decor-delete'
              : 'architect-selection-delete',
          l.delete,
          AppIconId.delete,
          () => _deleteSelected(ref),
          color: compact ? colors.error : Colors.redAccent,
        ),
        action(
          'architect-clear-selection',
          l.architectSelectionClear,
          AppIconId.close,
          _clearSelection,
        ),
        if (canAlign)
          ArchitectSelectionAction(
            id: 'projection-align',
            label: l.architectWallAlign,
            icon: const AppIcon(AppIconId.alignLeft),
            children: [
              action(
                'projection-align-left',
                l.architectProjectionAlignLeft,
                AppIconId.alignLeft,
                () => align('left'),
              ),
              action(
                'projection-align-right',
                l.architectProjectionAlignRight,
                AppIconId.alignRight,
                () => align('right'),
              ),
              action(
                'projection-align-sill',
                l.architectProjectionAlignSill,
                AppIconId.alignBottom,
                () => align('sill'),
              ),
              action(
                'projection-align-head',
                l.architectProjectionAlignHead,
                AppIconId.alignTop,
                () => align('head'),
              ),
            ],
          ),
      ],
    );
  }

  Widget _movePreviewActions(ArchitectProjectedElement ref) {
    final l = context.l10n;
    Widget displacement(bool horizontal, String label, AppIconId icon) =>
        Tooltip(
          message: label,
          child: ActionChip(
            key: ValueKey(
              horizontal ? 'projection-move-x' : 'projection-move-z',
            ),
            avatar: AppIcon(icon, size: 15),
            label: Text(project.formatLength(horizontal ? delta.dx : delta.dy)),
            onPressed: () => moveNumber(horizontal),
            visualDensity: VisualDensity.compact,
          ),
        );
    return Material(
      borderRadius: BorderRadius.circular(12),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.center,
          spacing: 4,
          children: [
            displacement(
              false,
              l.architectRoofMoveVerticalAction,
              AppIconId.swapVertical,
            ),
            if (widget.elevation)
              displacement(
                true,
                l.architectProjectionHorizontal,
                AppIconId.swapHorizontal,
              ),
            if (ref.kind == ArchitectProjectionKind.roof)
              IconButton(
                key: const ValueKey('projection-roof-snap'),
                tooltip: roofSnapEnabled
                    ? l.snapEnabledTooltip
                    : l.snapDisabledTooltip,
                icon: AppIcon(
                  roofSnapEnabled ? AppIconId.grid : AppIconId.gridOff,
                ),
                isSelected: roofSnapEnabled,
                onPressed: () =>
                    setState(() => roofSnapEnabled = !roofSnapEnabled),
              ),
            ArchitectDraftActionButton(
              buttonKey: const ValueKey('projection-move-cancel'),
              tooltip: l.cancel,
              onPressed: () => setState(_resetMovePreview),
            ),
            ArchitectDraftActionButton(
              buttonKey: const ValueKey('projection-move-apply'),
              tooltip: l.applyAction,
              confirm: true,
              onPressed: dragStart == null && delta.distance > .0001
                  ? _confirmMovePreview
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ref = selected;
    if (pitchEditing && ref?.kind == ArchitectProjectionKind.roof) {
      final roof = ref!.storey.roofs.firstWhere((r) => r.id == ref.id);
      return ArchitectRoofPitchEditor(
        roof: roof,
        elevation: ref.storey.elevation,
        origin: widget.origin,
        right: widget.right,
        toView: widget.toView,
        toScreen: widget.toScreen,
        onNavigate: widget.onNavigate,
        snap: pitchSnap,
        snapEnabled: roofSnapEnabled,
        onSnapEnabled: (value) => setState(() => roofSnapEnabled = value),
        onCancel: () => setState(() => pitchEditing = false),
        onApply: (next) {
          if (apply(
            () => UpdateArchitectRoofPlane(
              storeyId: ref.storey.id,
              roof: next,
            ).apply(project),
          )) {
            setState(() => pitchEditing = false);
          }
        },
      );
    }
    return LayoutBuilder(
      builder: (_, constraints) =>
          _buildCanvas(ref, _moveGrip(constraints.biggest)),
    );
  }

  Widget _buildCanvas(
    ArchitectProjectedElement? ref,
    ArchitectOffsetGrip? moveGrip,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerDown: (event) {
            _touchInput = event.kind == PointerDeviceKind.touch;
            if (_candidates != null) setState(() => _candidates = null);
            _contextHold?.cancel();
            if (_hasMovePreview && _pointers.isNotEmpty) {
              setState(_cancelGripDrag);
            }
            if (_pointers.isEmpty) {
              _contextDown = event.localPosition;
              _pointerDownMoveGrip =
                  event.buttons == kPrimaryButton &&
                  moveGrip?.hit(event.localPosition) == true;
              if (event.buttons == kPrimaryButton && !_hasMovePreview) {
                _contextHold = Timer(const Duration(milliseconds: 600), () {
                  if (mounted && dragStart == null && _pointers.length == 1) {
                    contextMenu(event.localPosition, event.position);
                  }
                });
              }
              _pointerDownView = widget.toView(event.localPosition);
              final moveHit =
                  _pointerDownMoveGrip ||
                  _hitDecorativeMoveHandle(event.localPosition);
              final drawingHit = moveHit
                  ? null
                  : widget.hitDrawingOverlay?.call(event.localPosition);
              final stretchHit = !moveHit && drawingHit == null
                  ? _hitDecorativeStretchHandle(event.localPosition)
                  : null;
              if (moveHit || stretchHit != null) {
                _stretchingIsLeft = stretchHit;
                _pointerDownHit = id;
              } else {
                _stretchingIsLeft = null;
                _pointerDownHit = drawingHit != null || _needsMoveCommand(ref)
                    ? null
                    : ArchitectProjectionEditing.pick(
                        project, widget.paths, _pointerDownView!, 10 / widget.scale,
                      );
              }
            }
            _pointers.add(event.pointer);
          },
          onPointerMove: (event) {
            if (_contextDown == null ||
                (event.localPosition - _contextDown!).distance > 6) {
              _contextHold?.cancel();
            }
          },
          onPointerUp: (event) {
            _contextHold?.cancel();
            _pointers.remove(event.pointer);
          },
          onPointerCancel: (event) => setState(() {
            _contextHold?.cancel();
            _pointers.remove(event.pointer);
            if (_hasMovePreview) {
              _cancelGripDrag();
              return;
            }
            dragStart = null;
            _stretchingIsLeft = null;
            delta = Offset.zero;
            snapContact = null;
            dragSnap = null;
            dragPath = null;
          }),
          onPointerSignal: widget.onNavigate == null
              ? null
              : (event) {
                  if (event is PointerScrollEvent) {
                    widget.onNavigate!(
                      Offset.zero,
                      event.scrollDelta.dy < 0 ? 1.1 : 1 / 1.1,
                      event.localPosition,
                    );
                  }
                },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onSecondaryTapUp: (d) =>
                contextMenu(d.localPosition, d.globalPosition),
            onTapUp: (details) {
              if (moveGrip?.hit(details.localPosition) == true) return;
              if (_hitDecorativeMoveHandle(details.localPosition)) return;
              final tap = details.localPosition;
              final measure = measureRects.entries
                      .where((entry) => entry.value.contains(tap))
                      .firstOrNull ??
                  measureRects.entries
                      .where((entry) => entry.value.inflate(6).contains(tap))
                      .firstOrNull;
              if (measure != null) {
                editDistance(measure.key);
                return;
              }
              if (_pickDrawingOverlay(tap, contextMenu: false)) return;
              if (_hitDecorativeStretchHandle(details.localPosition) != null) {
                return;
              }
              final point = widget.toView(details.localPosition);
              final hits = ArchitectProjectionEditing.pickAll(
                project,
                widget.paths,
                point,
                (_touchInput ? ArchitectSelectionCandidates.touchPixels : 10) /
                    widget.scale,
              );
              final hit = hits.firstOrNull;
              setState(() {
                _pipeSelectionRevision++;
                error = null;
                _candidates = _touchInput && hits.length > 1
                    ? ArchitectSelectionCandidates(hits, point)
                    : null;
                _setSelection(_candidates == null ? hit : null);
                _candidateProject = project;
                _candidateScreenOrigin = widget.toScreen(Offset.zero);
              });
              if (hit == null) widget.onMissTap?.call(details.localPosition);
            },
            onDoubleTap: id == null || _hasMovePreview ? null : properties,
            onScaleStart: ref == null && widget.onNavigate == null
                ? null
                : (d) {
                    _contextHold?.cancel();
                    setState(() => _candidates = null);
                    lastScale = 1;
                    // Gesture recognition can begin outside a thin roof after
                    // touch slop. Keep the element and point from pointer-down.
                    dragStart =
                        d.pointerCount == 1 &&
                            ref != null &&
                            _pointerDownHit == id &&
                            (!_needsMoveCommand(ref) ||
                                _pointerDownMoveGrip)
                        ? _pointerDownView
                        : null;
                    if (!_hasMovePreview) delta = Offset.zero;
                    _dragInitialDelta = delta;
                    if (dragStart != null && ref != null) {
                      if (!_hasMovePreview) _prepareDrag(ref);
                      setState(
                        () => updateDrag(widget.toView(d.localFocalPoint)),
                      );
                    }
                  },
            onScaleUpdate: ref == null && widget.onNavigate == null
                ? null
                : (d) {
                    if (dragStart != null &&
                        d.pointerCount == 1 &&
                        ref != null) {
                      setState(
                        () => updateDrag(widget.toView(d.localFocalPoint)),
                      );
                    } else {
                      if (dragStart != null) {
                        setState(() {
                          _cancelGripDrag();
                          _stretchingIsLeft = null;
                        });
                      }
                      widget.onNavigate?.call(
                        d.focalPointDelta,
                        d.scale / lastScale,
                        d.localFocalPoint,
                      );
                    }
                    lastScale = d.scale;
                  },
            onScaleEnd: ref == null && widget.onNavigate == null
                ? null
                : (_) {
                    if (_hasMovePreview) {
                      if (dragStart != null) {
                        setState(() {
                          dragStart = null;
                          _pointerDownMoveGrip = false;
                        });
                      }
                      return;
                    }
                    if (dragStart != null &&
                        id != null &&
                        delta.distance > .0001) {
                      if (_stretchingIsLeft != null) {
                        final isLeft = _stretchingIsLeft!;
                        apply(
                          () => ArchitectProjectionEditing.stretchDecorative(
                            project,
                            id!,
                            delta.dx,
                            widget.right,
                            isLeft: isLeft,
                          ),
                        );
                      } else {
                        apply(
                          () => ArchitectProjectionEditing.move(
                            project,
                            id!,
                            delta,
                            widget.right,
                            elevation: widget.elevation,
                          ),
                        );
                      }
                    }
                    setState(() {
                      dragStart = null;
                      _stretchingIsLeft = null;
                      delta = Offset.zero;
                      snapContact = null;
                      dragSnap = null;
                      dragPath = null;
                    });
                  },
            child: CustomPaint(
              painter: _ProjectionSelectionPainter(
                id == null
                    ? null
                    : dragStart != null || _hasMovePreview
                    ? dragPath
                    : widget.paths[id],
                delta,
                widget.toScreen,
                measures,
                measureRects,
                project.units,
                Theme.of(context).textTheme.bodyMedium?.fontFamily,
                (ref?.hasFacadeClearances == true) && widget.elevation,
                measureLabel: (measure) =>
                    '${label(measure.kind)} ${project.formatLength(measure.value)}',
                onEditMeasure: editDistance,
                selectionHudHeight: () => _selectionHudHeight,
                snapContact: snapContact,
                showMoveHandle: ref?.isDecorative == true,
                moveGrip: moveGrip,
                showStretchHandles:
                    widget.elevation && ref?.isDecorative == true,
                stretchingIsLeft: _stretchingIsLeft,
                handleLength: widget.handleLength,
              ),
            ),
          ),
        ),
        if (moveGrip != null)
          Positioned.fromRect(
            rect: Rect.fromCenter(
              center: moveGrip.point,
              width: 44,
              height: 44,
            ),
            child: const IgnorePointer(
              key: ValueKey('projection-move-grip'),
              child: SizedBox.expand(),
            ),
          ),
        ArchitectDownpipeHandle(
          controller: widget.controller,
          onNavigate: widget.onNavigate,
          selectionRevision: _pipeSelectionRevision,
          onSelected: () => setState(() {
            _setSelection(null);
            _candidates = null;
          }),
          roofIds: widget.paths.keys.toSet(),
          visibleAt: (id, p, z) =>
              widget.paths[id]?.contains(
                Offset(
                  (p - widget.origin).dx * widget.right.dx +
                      (p - widget.origin).dy * widget.right.dy,
                  z,
                ),
              ) ??
              false,
          toScreen: (p, z) => widget.toScreen(
            Offset(
              (p - widget.origin).dx * widget.right.dx +
                  (p - widget.origin).dy * widget.right.dy,
              z,
            ),
          ),
        ),
        if (_candidates case final session?)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                key: const ValueKey('architect-candidate-preview'),
                painter: ArchitectCandidateOutline(
                  widget.paths[session.current]!,
                  widget.toScreen,
                ),
              ),
            ),
          ),
        if (_candidates case final session?)
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: SafeArea(
              top: false,
              child: Center(
                child: ArchitectCandidatePicker(
                  labels: architectCandidateLabels(
                    context,
                    project,
                    session.ids,
                    includeStorey: true,
                  ),
                  index: session.index,
                  onIndex: _chooseCandidate,
                  onConfirm: _confirmCandidate,
                ),
              ),
            ),
          ),
        if (ref != null)
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: _ProjectionHud(
              onLayout: (height) => _selectionHudHeight = height + 8,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (error != null)
                      Material(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Text(
                            error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    if (_hasMovePreview)
                      _movePreviewActions(ref)
                    else
                      _selectionActions(context, ref),
                    if (ref.isOpening) _openingDimensions(ref),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// === SECTION: [SEC-08-WIDGET] WIDGET DECLARATIONS & PUBLIC API ===
// --- SUBSECTION: [TAG:ARCH_EDITOR_WIDGET_2] Profile grip geometry, selection painter and numeric dialog ---
/// Reports the action strip height during layout, before measuring badges.
class _ProjectionHud extends SingleChildRenderObjectWidget {
  const _ProjectionHud({required this.onLayout, required super.child});

  final ValueChanged<double> onLayout;

  @override
  _ProjectionHudBox createRenderObject(BuildContext context) =>
      _ProjectionHudBox(onLayout);

  @override
  void updateRenderObject(BuildContext context, _ProjectionHudBox renderObject) {
    renderObject.onLayout = onLayout;
  }
}

class _ProjectionHudBox extends RenderProxyBox {
  _ProjectionHudBox(this.onLayout);

  ValueChanged<double> onLayout;

  @override
  void performLayout() {
    super.performLayout();
    onLayout(size.height);
  }
}

ArchitectOffsetGrip _decorativeMoveGrip(
  Rect bounds,
  Offset Function(Offset) screen,
  double length,
) => ArchitectOffsetGrip(
  screen(bounds.bottomCenter),
  Offset(0, -(length > 0 ? length : ArchitectOffsetGrip.defaultLength)),
);

List<ArchitectOffsetGrip> _decorativeStretchGrips(
  Rect bounds,
  Offset Function(Offset) screen,
  double length, {
  double leftShift = 0,
  double rightShift = 0,
}) {
  final leader = ArchitectOffsetGrip.diagonal(length);
  return [
    ArchitectOffsetGrip(
      screen(Offset(bounds.left + leftShift, bounds.center.dy)),
      Offset(-leader.dx, leader.dy),
    ),
    ArchitectOffsetGrip(
      screen(Offset(bounds.right + rightShift, bounds.center.dy)),
      leader,
    ),
  ];
}

class _ProjectionSelectionPainter extends CustomPainter {
  final Path? path;
  final Offset delta;
  final Offset Function(Offset) screen;
  final List<ArchitectOpeningMeasure> measures;
  final Map<ArchitectOpeningMeasure, Rect> rects;
  final ArchitectUnit unit;
  final String? fontFamily;
  final bool horizontal;
  final String Function(ArchitectOpeningMeasure) measureLabel;
  final ValueChanged<ArchitectOpeningMeasure> onEditMeasure;
  final double Function() selectionHudHeight;
  final Offset? snapContact;
  final bool showMoveHandle;
  final ArchitectOffsetGrip? moveGrip;
  final bool showStretchHandles;
  final bool? stretchingIsLeft;
  final double handleLength;
  _ProjectionSelectionPainter(
    this.path,
    this.delta,
    this.screen,
    this.measures,
    this.rects,
    this.unit,
    this.fontFamily,
    this.horizontal, {
    required this.measureLabel,
    required this.onEditMeasure,
    required this.selectionHudHeight,
    this.snapContact,
    this.showMoveHandle = false,
    this.moveGrip,
    this.showStretchHandles = false,
    this.stretchingIsLeft,
    required this.handleLength,
  });

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) => [
    for (final entry in rects.entries)
      if ((Offset.zero & size).contains(entry.value.center))
        CustomPainterSemantics(
          rect: entry.value,
          properties: SemanticsProperties(
            label: measureLabel(entry.key),
            textDirection: ui.TextDirection.ltr,
            button: true,
            onTap: () => onEditMeasure(entry.key),
          ),
        ),
  ];

  Rect? _placeMeasureLabel(Offset target, Size badge, Rect viewport) {
    final minX = viewport.left + badge.width / 2;
    final maxX = viewport.right - badge.width / 2;
    final minY = viewport.top + badge.height / 2;
    final maxY = viewport.bottom - badge.height / 2;
    if (maxX < minX || maxY < minY) return null;

    final xs = <double>[target.dx];
    final ys = <double>[target.dy];
    const gap = 4.0;
    for (final occupied in rects.values) {
      xs.addAll([
        occupied.left - badge.width / 2 - gap,
        occupied.right + badge.width / 2 + gap,
      ]);
      ys.addAll([
        occupied.top - badge.height / 2 - gap,
        occupied.bottom + badge.height / 2 + gap,
      ]);
    }

    Rect? closest;
    var closestDistance = double.infinity;
    for (final x in xs) {
      for (final y in ys) {
        final center = Offset(x.clamp(minX, maxX), y.clamp(minY, maxY));
        final distance = (center - target).distanceSquared;
        if (distance >= closestDistance) continue;
        final box = Rect.fromCenter(
          center: center,
          width: badge.width,
          height: badge.height,
        );
        if (rects.values.any((other) => other.inflate(gap / 2).overlaps(box))) {
          continue;
        }
        closest = box;
        closestDistance = distance;
      }
    }
    return closest;
  }
  @override
  void paint(Canvas canvas, Size size) {
    rects.clear();
    if (path == null) return;
    final effectiveDelta = stretchingIsLeft == null ? delta : Offset.zero;
    final origin = screen(effectiveDelta),
        x = screen(effectiveDelta + const Offset(1, 0)) - origin,
        y = screen(effectiveDelta + const Offset(0, 1)) - origin;
    final matrix = Matrix4.identity()
      ..setEntry(0, 0, x.dx)
      ..setEntry(1, 0, x.dy)
      ..setEntry(0, 1, y.dx)
      ..setEntry(1, 1, y.dy)
      ..setEntry(0, 3, origin.dx)
      ..setEntry(1, 3, origin.dy);
    final selected = path!.transform(matrix.storage);
    canvas.drawPath(
      selected,
      Paint()..color = Colors.blue.withValues(alpha: .14),
    );
    canvas.drawPath(
      selected,
      Paint()
        ..color = Colors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    if (showStretchHandles) {
      final b = path!.getBounds();
      final leftView = Offset(
        b.left + (stretchingIsLeft == true ? delta.dx : 0),
        b.center.dy,
      );
      final rightView = Offset(
        b.right + (stretchingIsLeft == false ? delta.dx : 0),
        b.center.dy,
      );
      if (stretchingIsLeft != null) {
        final previewRect = Rect.fromPoints(
          screen(Offset(leftView.dx, b.top)),
          screen(Offset(rightView.dx, b.bottom)),
        );
        canvas.drawRect(
          previewRect,
          Paint()
            ..color = Colors.cyan
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      final moving = stretchingIsLeft == null ? delta.dx : 0.0;
      final grips = _decorativeStretchGrips(
        stretchingIsLeft == null ? b.shift(Offset(moving, delta.dy)) : b,
        screen,
        handleLength,
        leftShift: leftView.dx - b.left,
        rightShift: rightView.dx - b.right,
      );
      for (final grip in grips) {
        grip.paint(canvas);
      }
    }
    if (showMoveHandle) {
      _decorativeMoveGrip(
        path!.getBounds().shift(effectiveDelta),
        screen,
        handleLength,
      ).paint(canvas, color: const Color(0xFFB45309));
    }
    moveGrip?.paint(canvas, color: const Color(0xFF006064));
    if (snapContact != null) {
      final at = screen(snapContact!);
      final paint = Paint()
        ..color = Colors.cyan
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      canvas.drawRect(
        Rect.fromCenter(center: at, width: 12, height: 12),
        paint,
      );
      canvas.drawLine(at - const Offset(9, 0), at + const Offset(9, 0), paint);
      canvas.drawLine(at - const Offset(0, 9), at + const Offset(0, 9), paint);
    }
    final badgeViewport = Rect.fromLTRB(
      5,
      5,
      size.width - 5,
      size.height - selectionHudHeight() - 5,
    );
    for (final m in measures) {
      if (!horizontal &&
          (m.kind == ArchitectOpeningDistance.left ||
              m.kind == ArchitectOpeningDistance.right)) {
        continue;
      }
      final a = screen(m.from), b = screen(m.to);
      final lateral =
          m.kind == ArchitectOpeningDistance.left ||
          m.kind == ArchitectOpeningDistance.right;
      final floor = measures
          .where((m) => m.kind == ArchitectOpeningDistance.sill)
          .firstOrNull;
      // Keep the editable dimensions separate around small openings.
      final offset = lateral
          ? Offset(
              0,
              (floor == null ? a.dy : screen(floor.from).dy) + 24 - a.dy,
            )
          : Offset(selected.getBounds().right + 25 - a.dx, 0);
      final paint = Paint()
        ..color = Colors.blue
        ..strokeWidth = .8;
      canvas.drawLine(a, a + offset * 1.25, paint);
      canvas.drawLine(b, b + offset * 1.25, paint);
      canvas.drawLine(a + offset, b + offset, paint);
      for (final p in [a + offset, b + offset]) {
        canvas.drawLine(
          p - const Offset(3, -3),
          p + const Offset(3, -3),
          paint,
        );
      }
      final tp = TextPainter(
        text: TextSpan(
          text: unit.format(m.value),
          style: TextStyle(
            fontSize: 12,
            color: Colors.blue.shade800,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      final box = _placeMeasureLabel(
        (a + b) / 2 + offset,
        Size(tp.width + 8, tp.height + 8),
        badgeViewport,
      );
      if (box != null) {
        rects[m] = box;
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(3)),
          Paint()..color = Colors.white,
        );
        tp.paint(canvas, box.topLeft + const Offset(4, 4));
      }
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(covariant _ProjectionSelectionPainter oldDelegate) => true;
}

class _ProjectionNumberDialog extends StatefulWidget {
  final String title, unit;
  final double value;
  final int decimals;
  final bool signed;
  const _ProjectionNumberDialog({
    required this.title,
    required this.unit,
    required this.value,
    required this.decimals,
    this.signed = false,
  });

  @override
  State<_ProjectionNumberDialog> createState() =>
      _ProjectionNumberDialogState();
}

class _ProjectionNumberDialogState extends State<_ProjectionNumberDialog> {
  late double _draft = widget.value;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: SizedBox(
        width: 260,
        child: ArchitectWallDraftingPanel(
          length: _draft,
          unit: widget.unit,
          decimals: widget.decimals,
          title: widget.title,
          endLabel: context.l10n.save,
          keypadInitiallyOpen: true,
          showContinue: false,
          showDirection: false,
          minimumLength: widget.signed ? -double.infinity : 0.0,
          onLength: (val) => _draft = val,
          onEnd: () => Navigator.pop(context, _draft),
          onContinue: () {},
          onUnlock: () {},
          onCancel: () => Navigator.pop(context, null),
        ),
      ),
    );
  }
}
