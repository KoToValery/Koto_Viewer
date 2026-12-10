import 'package:kotoview/src/core/icons/app_icon.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/services/ui_settings_service.dart';
import '../../bim_editing/interaction/bim_pointer_interaction.dart';
import '../../bim_editing/models/bim_context_menu_settings.dart';
import '../../bim_editing/widgets/bim_edit_actions.dart';
import '../../cad_3d/cad_3d_controller.dart';
import '../../cad_3d/models/mesh_3d.dart';
import '../../cad_3d/rendering/cad_3d_backend.dart';
import '../../cad_3d/rendering/cad_3d_labels.dart';
import '../../cad_3d/rendering/cad_3d_mesh_painter.dart';
import '../../cad_3d/rendering/cad_3d_picking.dart';
import '../../cad_3d/rendering/cad_3d_gpu_platform.dart';
import '../../cad_3d/widgets/cad_3d_viewport.dart';
import '../models/architect_project.dart';
import '../rendering/architect_3d_annotations.dart';
import '../rendering/architect_3d_builder.dart';
import '../rendering/architect_3d_finishes.dart';
import '../services/architect_landscape_tool.dart';
import '../services/architect_projection_loader.dart';
import '../services/architect_terrain_composite.dart';
import 'architect_projection_status.dart';
import 'architect_radial_menu.dart';

/// Caches the architectural scene independently of workspace and camera builds.
class Architect3dViewport extends StatefulWidget {
  final ArchitectProject project;
  final Cad3DController controller;
  final VoidCallback? onBackToPlan;
  final ValueChanged<String>? onProperties;
  final ValueChanged<String>? onDeleteDecorative;
  final void Function(String id, {required bool rotate})? onTransformDecorative;
  final Widget? Function(String elementId)? selectionSettingsBuilder;
  final void Function(Offset position, double elevation)? onPlaceLevel;
  final Future<void> Function(String levelId)? onEditLevelElevation;
  final Future<void> Function(String levelId)? onDeleteLevel;
  final Future<void> Function(String levelId, Offset position, double elevation)?
      onMoveLevel;
  final Future<void> Function(String spotId)? onEditSpotElevation;
  final Future<void> Function(String spotId)? onDeleteSpot;
  final Future<void> Function(String spotId, Offset position)? onMoveSpot;
  final Future<void> Function(Offset position, ArchitectTerrainState state)?
      onAddSpot;
  const Architect3dViewport({
    super.key,
    required this.project,
    required this.controller,
    this.onBackToPlan,
    this.onProperties,
    this.onDeleteDecorative,
    this.onTransformDecorative,
    this.selectionSettingsBuilder,
    this.onPlaceLevel,
    this.onEditLevelElevation,
    this.onDeleteLevel,
    this.onMoveLevel,
    this.onEditSpotElevation,
    this.onDeleteSpot,
    this.onMoveSpot,
    this.onAddSpot,
  });

  @override
  State<Architect3dViewport> createState() => _Architect3dViewportState();
}

typedef _Scene = ({Mesh3D mesh, Map<Triangle3D, String> sources});

enum _PlacementTool { measure, level, spotZ }

class _Architect3dViewportState extends State<Architect3dViewport> {
  static const _selectionColor = Color(0xFF007CC4);
  _Scene? _scene;
  Mesh3D? _highlightedMesh;
  Set<Triangle3D> _highlightedTriangles = const {};
  String? _selectedId;
  String? _selectedSpotZId;
  String? _movingSpotZId;
  String? _hoveredSpotZId;
  String? _selectedLevelId;
  String? _movingLevelId;
  String? _hoveredLevelId;
  String? _selectedMeasureId;
  String? _hoveredMeasureId;
  Offset? _menuPosition;
  _PlacementTool? _placementTool;
  Vector3? _measureStart;
  Vector3? _measureEnd;
  final List<Architect3dMeasureEntry> _measurements = [];
  int _nextMeasureId = 0;
  Cad3DProjection? _lastProjection;
  Size _viewportSize = Size.zero;
  int? _spotTapPointer;
  Offset? _spotTapDownPos;
  Duration? _spotTapDownTime;
  late final ArchitectProjectionLoader<_Scene> _loader =
      ArchitectProjectionLoader<_Scene>(() {
        if (mounted) setState(() => _setScene(_loader.data));
      });
  Cad3DShadingMode _shading = Cad3DShadingMode.smoothShaded;
  bool _nativeDepth = true;
  bool _showTextures = defaultTargetPlatform != TargetPlatform.android;
  bool _loadedDisplayPreference = false;

  Object get _texturePreferenceKey => (Architect3dViewport, widget.project.id);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedDisplayPreference) return;
    _loadedDisplayPreference = true;
    final preference = PageStorage.maybeOf(
      context,
    )?.readState(context, identifier: _texturePreferenceKey);
    if (preference is bool) _showTextures = preference;
    _rebuild();
  }

  void _rebuild() {
    final project = widget.project;
    final sources = <Triangle3D, String>{};
    final presets = _showTextures && _nativeDepth && cad3dTextureSupported
        ? Architect3dFinishes.usedBy(project)
        : null;
    if ((presets == null || presets.isEmpty) &&
        !project.storeys.any((s) => s.walls.any((w) => w.system.isSpecial))) {
      _loader.invalidate();
      final mesh = Architect3dBuilder.buildProjectMesh(
        project,
        sources: sources,
        detailedTerrainSources: true,
        finishes: const Architect3dFinishes(),
      );
      _setScene((mesh: mesh, sources: sources));
      return;
    }
    _loader.ensure(project, presets?.isNotEmpty == true, () async {
      final mesh = await Architect3dBuilder.buildProjectMeshAsync(
        project,
        sources: sources,
        detailedTerrainSources: true,
        finishes: presets == null || presets.isEmpty
            ? const Architect3dFinishes()
            : await Architect3dFinishes.load(presets),
      );
      return (mesh: mesh, sources: sources);
    });
  }

  void _setScene(_Scene? scene) {
    _scene = scene;
    _updateHighlight();
  }

  bool get _hasSpotZActions =>
      widget.onEditSpotElevation != null ||
      widget.onDeleteSpot != null ||
      widget.onMoveSpot != null ||
      widget.onAddSpot != null ||
      widget.onProperties != null;

  ArchitectTerrainState? get _spotStateFilter {
    final id = _selectedId;
    if (id == ArchitectTerrainComposite.existingSelectionId) {
      return ArchitectTerrainState.existing;
    }
    if (id == ArchitectTerrainComposite.proposedSelectionId) {
      return ArchitectTerrainState.proposed;
    }
    return null;
  }

  bool get _isTerrainSelected =>
      _selectedId != null &&
      (ArchitectTerrainComposite.selectionState(_selectedId!) != null ||
          ArchitectLandscapeTool.terrainStateOf(widget.project, _selectedId!) !=
              null);

  bool get _showSpotZMarkers =>
      _placementTool == _PlacementTool.spotZ ||
      _selectedSpotZId != null ||
      _movingSpotZId != null ||
      _isTerrainSelected;

  bool get _hasSelectableAnnotations =>
      _showSpotZMarkers ||
      widget.project.elevationMarkers3d.isNotEmpty ||
      _measurements.isNotEmpty;

  Cad3DProjection? _activeProjection() {
    if (_lastProjection != null) return _lastProjection;
    final scene = _scene;
    if (scene == null || _viewportSize.isEmpty) return null;
    return Cad3DProjection(
      camera: widget.controller.camera,
      bounds: scene.mesh.bounds,
      viewport: _viewportSize,
      filament: _nativeDepth && Cad3DRenderBackend.acceleratedAvailable,
    );
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq <= 1e-6) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
        .clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  ({String kind, String id, Offset handle})? _hitAnnotation(
    Offset position, {
    required bool compactTouch,
  }) {
    if (!_hasSelectableAnnotations) return null;
    final projection = _activeProjection();
    if (projection == null || _viewportSize.isEmpty) return null;

    final sharedHandles = <Offset>[];
    final measureMarkers = Architect3dAnnotationPainter.layoutMeasureMarkers(
      projection: projection,
      project: widget.project,
      size: _viewportSize,
      compactTouch: compactTouch,
      measurements: _measurements,
      placedHandles: sharedHandles,
    );
    final levelMarkers = Architect3dAnnotationPainter.layoutLevelMarkers(
      projection: projection,
      project: widget.project,
      size: _viewportSize,
      compactTouch: compactTouch,
      placedHandles: sharedHandles,
    );
    final spotMarkers = _showSpotZMarkers
        ? Architect3dAnnotationPainter.layoutSpotMarkers(
            projection: projection,
            project: widget.project,
            size: _viewportSize,
            compactTouch: compactTouch,
            stateFilter: _spotStateFilter,
            placedHandles: sharedHandles,
          )
        : const <Architect3dSpotMarker>[];

    final tol = compactTouch ? 24.0 : 15.0;
    final segTol = compactTouch ? 16.0 : 9.0;
    final badgeInflate = compactTouch ? 6.0 : 3.0;

    // 1. Prioritize direct taps/hovers on the leader handle dots first so overlapping badges don't steal them.
    for (final m in spotMarkers.reversed) {
      if ((m.handle - position).distance <= tol) {
        return (kind: 'spot', id: m.spot.id, handle: m.handle);
      }
    }
    for (final m in levelMarkers.reversed) {
      if ((m.handle - position).distance <= tol) {
        return (kind: 'level', id: m.marker.id, handle: m.handle);
      }
    }
    for (final m in measureMarkers.reversed) {
      if ((m.handle - position).distance <= tol) {
        return (kind: 'measure', id: m.id, handle: m.handle);
      }
    }

    // 2. Fallback to anchors, badges, and line/stem segments.
    for (final m in spotMarkers.reversed) {
      if ((m.anchor - position).distance <= tol ||
          m.badgeRect.inflate(badgeInflate).contains(position)) {
        return (kind: 'spot', id: m.spot.id, handle: m.handle);
      }
    }
    for (final m in levelMarkers.reversed) {
      if ((m.anchor - position).distance <= tol ||
          (m.elbow - position).distance <= tol ||
          m.badgeRect.inflate(badgeInflate).contains(position) ||
          _distToSegment(position, m.anchor, m.elbow) <= segTol ||
          _distToSegment(position, m.elbow, m.handle) <= segTol) {
        return (kind: 'level', id: m.marker.id, handle: m.handle);
      }
    }
    for (final m in measureMarkers.reversed) {
      if (m.badgeRect.inflate(badgeInflate).contains(position) ||
          (m.p1 - position).distance <= tol ||
          (m.p2 - position).distance <= tol ||
          _distToSegment(position, m.anchor, m.handle) <= segTol ||
          _distToSegment(position, m.p1, m.p2) <= segTol) {
        return (kind: 'measure', id: m.id, handle: m.handle);
      }
    }
    return null;
  }

  void _selectAnnotation(({String kind, String id, Offset handle}) hit) {
    setState(() {
      _selectedId = null;
      _selectedSpotZId = hit.kind == 'spot' ? hit.id : null;
      _selectedLevelId = hit.kind == 'level' ? hit.id : null;
      _selectedMeasureId = hit.kind == 'measure' ? hit.id : null;
      _menuPosition = hit.handle;
      _updateHighlight();
    });
  }

  void _togglePlacement(_PlacementTool tool) {
    setState(() {
      _placementTool = _placementTool == tool ? null : tool;
      _selectedId = null;
      _selectedSpotZId = null;
      _movingSpotZId = null;
      _hoveredSpotZId = null;
      _selectedLevelId = null;
      _movingLevelId = null;
      _hoveredLevelId = null;
      _selectedMeasureId = null;
      _hoveredMeasureId = null;
      _menuPosition = null;
      _updateHighlight();
      _measureStart = null;
      _measureEnd = null;
    });
  }

  void _placeMeasurePoint(Vector3 point) {
    setState(() {
      if (_measureStart == null || _measureEnd != null) {
        _measureStart = point;
        _measureEnd = null;
      } else if (_measureStart!.distanceTo(point) > 1e-6) {
        _measureEnd = point;
        _measurements.add((
          id: 'meas-3d-${_nextMeasureId++}',
          start: _measureStart!,
          end: point,
        ));
      }
    });
  }

  void _placeLevel(Vector3 point) =>
      widget.onPlaceLevel?.call(Offset(point.x, point.y), point.z);

  void _pick(Offset position, Cad3DPickRay? ray) {
    final scene = _scene;
    if (scene == null || _loader.loading || _loader.failed) return;
    final compactTouch = MediaQuery.sizeOf(context).shortestSide < 600;
    final twoSided =
        _shading == Cad3DShadingMode.wireframe ||
        _shading == Cad3DShadingMode.xray;

    if (_movingSpotZId case final movingId?) {
      final hit = ray?.firstHit(scene.mesh.triangles, twoSided: twoSided);
      final hitId = hit == null ? null : scene.sources[hit.triangle];
      final hitTerrainState = hitId == null
          ? null
          : (ArchitectTerrainComposite.selectionState(hitId) ??
                ArchitectLandscapeTool.terrainStateOf(widget.project, hitId));
      if (hit != null && hitTerrainState != null) {
        setState(() {
          _movingSpotZId = null;
          _menuPosition = null;
        });
        widget.onMoveSpot?.call(movingId, Offset(hit.point.x, hit.point.y));
        return;
      }
      if (ray == null) return;
      setState(() => _movingSpotZId = null);
    }

    if (_movingLevelId case final movingLevelId?) {
      final hit = ray?.firstHit(scene.mesh.triangles, twoSided: twoSided);
      if (hit != null) {
        setState(() {
          _movingLevelId = null;
          _menuPosition = null;
        });
        widget.onMoveLevel?.call(
          movingLevelId,
          Offset(hit.point.x, hit.point.y),
          hit.point.z,
        );
        return;
      }
      if (ray == null) return;
      setState(() => _movingLevelId = null);
    }

    final annHit = _hitAnnotation(position, compactTouch: compactTouch);
    if (annHit != null) {
      _selectAnnotation(annHit);
      return;
    }

    final hit = ray?.firstHit(scene.mesh.triangles, twoSided: twoSided);
    final id = scene.sources[hit?.triangle];
    if (_placementTool == _PlacementTool.spotZ && hit != null && id != null) {
      final terrainState =
          ArchitectTerrainComposite.selectionState(id) ??
          ArchitectLandscapeTool.terrainStateOf(widget.project, id);
      if (terrainState != null && widget.onAddSpot != null) {
        setState(() {
          _selectedSpotZId = null;
          _selectedLevelId = null;
          _selectedMeasureId = null;
          _menuPosition = null;
        });
        widget.onAddSpot!(Offset(hit.point.x, hit.point.y), terrainState);
        return;
      }
    }

    setState(() {
      _selectedSpotZId = null;
      _selectedLevelId = null;
      _selectedMeasureId = null;
      _menuPosition = id == null ? null : position;
      if (_selectedId != id) {
        _selectedId = id;
        _updateHighlight();
      }
    });
  }

  void _updateHighlight() {
    _highlightedMesh = null;
    _highlightedTriangles = const {};
    final scene = _scene;
    final id = _selectedId;
    if (scene == null || id == null) return;
    if (!scene.sources.containsValue(id)) {
      _selectedId = null;
      _menuPosition = null;
      return;
    }

    final highlighted = <Triangle3D>{};
    final mesh = scene.mesh;
    Triangle3D highlight(Triangle3D face) {
      final selected = Triangle3D(
        v0: face.v0,
        v1: face.v1,
        v2: face.v2,
        normal: face.normal,
        vertexNormals: face.vertexNormals,
        isDoubleSided: face.isDoubleSided || face.material?.doubleSided == true,
        color: _selectionColor.withValues(alpha: face.color?.a ?? 1),
        depthBias: face.depthBias,
      );
      highlighted.add(selected);
      return selected;
    }

    _highlightedMesh = Mesh3D(
      name: mesh.name,
      bounds: mesh.bounds,
      surfaceArea: mesh.surfaceArea,
      volume: mesh.volume,
      triangles: [
        for (final face in mesh.triangles)
          scene.sources[face] == id ? highlight(face) : face,
      ],
    );
    _highlightedTriangles = highlighted;
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(Architect3dViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedSpotZId != null &&
        ArchitectLandscapeTool.terrainStateOf(
              widget.project,
              _selectedSpotZId!,
            ) ==
            null) {
      _selectedSpotZId = null;
      _movingSpotZId = null;
      _menuPosition = null;
    }
    if (_selectedLevelId != null &&
        !widget.project.elevationMarkers3d.any(
          (m) => m.id == _selectedLevelId,
        )) {
      _selectedLevelId = null;
      _movingLevelId = null;
      _hoveredLevelId = null;
      _menuPosition = null;
    }
    if (!identical(oldWidget.project.storeys, widget.project.storeys) ||
        !identical(oldWidget.project.layers, widget.project.layers) ||
        !identical(
          oldWidget.project.elementLayers,
          widget.project.elementLayers,
        ) ||
        !identical(
          oldWidget.project.slabAssemblies,
          widget.project.slabAssemblies,
        ) ||
        !identical(
          oldWidget.project.existingTerrain,
          widget.project.existingTerrain,
        ) ||
        !identical(
          oldWidget.project.proposedTerrain,
          widget.project.proposedTerrain,
        )) {
      _rebuild();
    }
  }

  BimContextMenuSettings _spotRadialMenuSettings(AppLocalizations l10n) {
    final mode = UiSettingsService.contextMenu.value.mode;
    return BimContextMenuSettings(
      mode: mode,
      selectedPresetId: 'spot-z-3d',
      presets: [
        BimContextMenuPreset(
          id: 'spot-z-3d',
          name: l10n.architectTerrainModeSpot,
          mode: mode,
          slots: const [
            BimEditAction.edit,
            BimEditAction.move,
            BimEditAction.properties,
            BimEditAction.delete,
            null,
            null,
            null,
            null,
          ],
        ),
      ],
    );
  }

  Widget _displayMenu(AppLocalizations l10n) => PopupMenuButton<Object>(
    key: const ValueKey('architect-3d-display'),
    tooltip: l10n.shadingModeTitle,
    icon: AppIcon(_shading.iconId),
    onSelected: (value) => setState(() {
      if (value is Cad3DShadingMode) {
        _shading = value;
      } else if (value == 'textures') {
        _showTextures = !_showTextures;
        PageStorage.maybeOf(context)?.writeState(
          context,
          _showTextures,
          identifier: _texturePreferenceKey,
        );
        _rebuild();
      } else {
        _nativeDepth = !_nativeDepth;
        _rebuild();
      }
    }),
    itemBuilder: (_) => [
      for (final mode in Cad3DShadingMode.values)
        CheckedPopupMenuItem(
          value: mode,
          checked: _shading == mode,
          child: AppMenuLabel(
            icon: mode.iconId,
            child: Text(mode.localizedLabel(l10n)),
          ),
        ),
      if (Cad3DRenderBackend.acceleratedAvailable) ...[
        const PopupMenuDivider(),
        CheckedPopupMenuItem(
          value: 'nativeDepth',
          checked: _nativeDepth,
          child: AppMenuLabel(
            icon: AppIconId.layers,
            child: Text(l10n.cad3dNativeDepthOn),
          ),
        ),
      ],
      if (cad3dTextureSupported && _nativeDepth)
        CheckedPopupMenuItem(
          value: 'textures',
          checked: _showTextures,
          child: Text(l10n.architectTextures),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compactTouch = MediaQuery.sizeOf(context).shortestSide < 600;
    final mesh = _highlightedMesh ?? _scene?.mesh;
    final selectedId = _selectedId;
    final canDeleteDecorative =
        selectedId != null &&
        widget.onDeleteDecorative != null &&
        widget.project.storeys.any(
          (storey) =>
              storey.decorativeElements.any((decor) => decor.id == selectedId),
        );
    final selectedSpotZId = _selectedSpotZId;
    final selectedLevelId = _selectedLevelId;
    final selectedMeasureId = _selectedMeasureId;
    final menuPosition = _menuPosition;
    final settings = selectedId == null
        ? null
        : widget.selectionSettingsBuilder?.call(selectedId);
    final measureStart = _measureStart;
    final measureEnd = _measureEnd;
    final measuring = _placementTool == _PlacementTool.measure;
    final spotZActive = _placementTool == _PlacementTool.spotZ;
    final showSpotZ = _showSpotZMarkers;
    final String? statusMessage = _movingSpotZId != null
        ? l10n.architect3dSpotZMoveHint
        : _movingLevelId != null
        ? l10n.architect3dLevelMoveHint
        : spotZActive
        ? l10n.architect3dSpotZHint
        : !measuring
        ? null
        : measureStart == null
        ? l10n.cad3dFirstPoint
        : measureEnd == null
        ? l10n.cad3dSecondPoint
        : widget.project.formatLength(measureStart.distanceTo(measureEnd));
    final hasHoverAnnotation =
        _hoveredSpotZId != null ||
        _hoveredLevelId != null ||
        _hoveredMeasureId != null;
    final MouseCursor cursor = (_movingSpotZId != null || _movingLevelId != null)
        ? SystemMouseCursors.precise
        : hasHoverAnnotation
        ? SystemMouseCursors.click
        : spotZActive || _placementTool == _PlacementTool.level || measuring
        ? SystemMouseCursors.precise
        : MouseCursor.defer;
    final viewport = LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = constraints.biggest;
        return MouseRegion(
          cursor: cursor,
          onHover: compactTouch
              ? null
              : (event) {
                  final hit = _hitAnnotation(
                    event.localPosition,
                    compactTouch: false,
                  );
                  final nextSpot = hit?.kind == 'spot' ? hit!.id : null;
                  final nextLevel = hit?.kind == 'level' ? hit!.id : null;
                  final nextMeasure = hit?.kind == 'measure' ? hit!.id : null;
                  if (nextSpot != _hoveredSpotZId ||
                      nextLevel != _hoveredLevelId ||
                      nextMeasure != _hoveredMeasureId) {
                    setState(() {
                      _hoveredSpotZId = nextSpot;
                      _hoveredLevelId = nextLevel;
                      _hoveredMeasureId = nextMeasure;
                    });
                  }
                },
          onExit: compactTouch
              ? null
              : (_) {
                  if (_hoveredSpotZId != null ||
                      _hoveredLevelId != null ||
                      _hoveredMeasureId != null) {
                    setState(() {
                      _hoveredSpotZId = null;
                      _hoveredLevelId = null;
                      _hoveredMeasureId = null;
                    });
                  }
                },
          child: Stack(
            children: [
              if (mesh != null)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: _loader.loading || _loader.failed,
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (event) {
                        if (!compactTouch ||
                            event.kind != PointerDeviceKind.touch ||
                            !_hasSelectableAnnotations) {
                          _spotTapPointer = null;
                          return;
                        }
                        _spotTapPointer = event.pointer;
                        _spotTapDownPos = event.localPosition;
                        _spotTapDownTime = event.timeStamp;
                      },
                      onPointerUp: (event) {
                        final pointer = _spotTapPointer;
                        final downPos = _spotTapDownPos;
                        final downTime = _spotTapDownTime;
                        _spotTapPointer = null;
                        if (pointer != event.pointer ||
                            downPos == null ||
                            downTime == null ||
                            !compactTouch ||
                            !_hasSelectableAnnotations ||
                            _movingSpotZId != null ||
                            _movingLevelId != null) {
                          return;
                        }
                        if ((event.localPosition - downPos).distance > 12.0 ||
                            event.timeStamp - downTime >=
                                BimPointerInteraction.placementHoldDuration) {
                          return;
                        }
                        final annHit = _hitAnnotation(
                          event.localPosition,
                          compactTouch: true,
                        );
                        if (annHit != null) {
                          _selectAnnotation(annHit);
                        }
                      },
                      onPointerCancel: (_) => _spotTapPointer = null,
                      child: Cad3DViewport(
                      mesh: mesh,
                      controller: widget.controller,
                      unitsPerMeter: 1,
                      theme: Cad3DTheme.lightStudio,
                      shadingMode: _shading,
                      preferNativeDepth: _nativeDepth,
                      onSceneTap: _pick,
                      onPointPlaced: switch (_placementTool) {
                        _PlacementTool.measure => _placeMeasurePoint,
                        _PlacementTool.level => _placeLevel,
                        _PlacementTool.spotZ || null => null,
                      },
                      annotationPainter:
                          measureStart == null &&
                              _measurements.isEmpty &&
                              widget.project.elevationMarkers3d.isEmpty &&
                              !showSpotZ
                          ? null
                          : (projection) {
                              _lastProjection = projection;
                              return Architect3dAnnotationPainter(
                                projection: projection,
                                project: widget.project,
                                start: measureEnd == null ? measureStart : null,
                                measurements: _measurements,
                                showSpotZ: showSpotZ,
                                spotStateFilter: _spotStateFilter,
                                selectedSpotId: selectedSpotZId,
                                hoveredSpotId: _hoveredSpotZId,
                                selectedMeasureId: selectedMeasureId,
                                hoveredMeasureId: _hoveredMeasureId,
                                selectedLevelId: selectedLevelId,
                                hoveredLevelId: _hoveredLevelId,
                                compactTouch: compactTouch,
                              );
                            },
                      precisionTouchPicking: compactTouch,
                      selectedTriangles: _highlightedTriangles,
                      selectionColor: _selectionColor,
                      ),
                    ),
                  ),
                ),
              if (_loader.loading || _loader.failed)
                Positioned.fill(
                  child: ArchitectProjectionStatus(
                    failed: _loader.failed,
                    onRetry: () => setState(() {
                      _loader.invalidate();
                      _rebuild();
                    }),
                  ),
                ),
              Positioned(
                top: 12,
                left: 12,
                child: Material(
                  color: Cad3DTheme.lightStudio.background,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _displayMenu(l10n),
                      IconButton(
                        key: const ValueKey('architect-3d-measure'),
                        tooltip: l10n.architectToolMeasure,
                        isSelected: measuring,
                        onPressed: () =>
                            _togglePlacement(_PlacementTool.measure),
                        icon: const AppIcon(AppIconId.measure),
                        selectedIcon: AppIcon(
                          AppIconId.measure,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      if (widget.onPlaceLevel != null)
                        IconButton(
                          key: const ValueKey('architect-3d-level'),
                          tooltip: l10n.architectToolLevel,
                          isSelected: _placementTool == _PlacementTool.level,
                          onPressed: () =>
                              _togglePlacement(_PlacementTool.level),
                          icon: const AppIcon(AppIconId.level),
                          selectedIcon: AppIcon(
                            AppIconId.level,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      if (_hasSpotZActions)
                        IconButton(
                          key: const ValueKey('architect-3d-spot-z'),
                          tooltip: l10n.architectTerrainModeSpot,
                          isSelected: spotZActive,
                          onPressed: () =>
                              _togglePlacement(_PlacementTool.spotZ),
                          icon: const AppIcon(AppIconId.locationEdit),
                          selectedIcon: AppIcon(
                            AppIconId.locationEdit,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (statusMessage != null)
                Positioned(
                  top: 66,
                  left: 12,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Cad3DTheme.lightStudio.background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          statusMessage,
                          key: ValueKey(
                            measuring
                                ? 'architect-3d-measure-status'
                                : 'architect-3d-spot-z-status',
                          ),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: const Color(0xff212121)),
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.onBackToPlan != null)
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: SafeArea(
                    top: false,
                    left: false,
                    child: Material(
                      color: const Color(0xFF1E1E26).withValues(alpha: 0.92),
                      elevation: 3,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        key: const ValueKey('architect-3d-back-to-plan'),
                        borderRadius: BorderRadius.circular(24),
                        onTap: widget.onBackToPlan,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppIcon(
                                  AppIconId.back,
                                  size: 16,
                                  color: Color(0xFF00E5FF),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.architectView2D,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (!_loader.loading &&
                  !_loader.failed &&
                  selectedSpotZId != null &&
                  menuPosition != null)
                Positioned.fill(
                  child: ArchitectRadialMenu(
                    center: menuPosition,
                    availableOnly: true,
                    settings: _spotRadialMenuSettings(l10n),
                    items: [
                      if (widget.onEditSpotElevation != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.edit,
                          icon: AppIconId.elevation,
                          label: l10n.architectTerrainEditElevation,
                          color: const Color(0xFF00E5FF),
                        ),
                      if (widget.onMoveSpot != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.move,
                          icon: BimEditActions.icon(BimEditAction.move),
                          label: BimEditActions.contextLabel(
                            BimEditAction.move,
                            l10n,
                          ),
                          color: const Color(0xFFFFB300),
                        ),
                      if (widget.onProperties != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.properties,
                          icon: BimEditActions.contextIcon(
                            BimEditAction.properties,
                          ),
                          label: BimEditActions.contextLabel(
                            BimEditAction.properties,
                            l10n,
                          ),
                          color: const Color(0xFFB388FF),
                        ),
                      if (widget.onDeleteSpot != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.delete,
                          icon: BimEditActions.icon(BimEditAction.delete),
                          label: BimEditActions.contextLabel(
                            BimEditAction.delete,
                            l10n,
                          ),
                          color: Colors.redAccent,
                        ),
                    ],
                    onActionSelected: (action) {
                      setState(() => _menuPosition = null);
                      switch (action) {
                        case BimEditAction.edit:
                          widget.onEditSpotElevation?.call(selectedSpotZId);
                        case BimEditAction.move:
                          setState(() => _movingSpotZId = selectedSpotZId);
                        case BimEditAction.properties:
                          widget.onProperties?.call(selectedSpotZId);
                        case BimEditAction.delete:
                          setState(() => _selectedSpotZId = null);
                          widget.onDeleteSpot?.call(selectedSpotZId);
                        default:
                          break;
                      }
                    },
                    onDismiss: () => setState(() => _menuPosition = null),
                  ),
                )
              else if (!_loader.loading &&
                  !_loader.failed &&
                  selectedLevelId != null &&
                  menuPosition != null)
                Positioned.fill(
                  child: ArchitectRadialMenu(
                    center: menuPosition,
                    availableOnly: true,
                    settings: _spotRadialMenuSettings(l10n),
                    items: [
                      if (widget.onEditLevelElevation != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.edit,
                          icon: AppIconId.elevation,
                          label: l10n.architectTerrainEditElevation,
                          color: const Color(0xFF00E5FF),
                        ),
                      if (widget.onMoveLevel != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.move,
                          icon: BimEditActions.icon(BimEditAction.move),
                          label: BimEditActions.contextLabel(
                            BimEditAction.move,
                            l10n,
                          ),
                          color: const Color(0xFFFFB300),
                        ),
                      if (widget.onDeleteLevel != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.delete,
                          icon: BimEditActions.icon(BimEditAction.delete),
                          label: BimEditActions.contextLabel(
                            BimEditAction.delete,
                            l10n,
                          ),
                          color: Colors.redAccent,
                        ),
                    ],
                    onActionSelected: (action) {
                      setState(() => _menuPosition = null);
                      switch (action) {
                        case BimEditAction.edit:
                          widget.onEditLevelElevation?.call(selectedLevelId);
                        case BimEditAction.move:
                          setState(() => _movingLevelId = selectedLevelId);
                        case BimEditAction.delete:
                          setState(() => _selectedLevelId = null);
                          widget.onDeleteLevel?.call(selectedLevelId);
                        default:
                          break;
                      }
                    },
                    onDismiss: () => setState(() => _menuPosition = null),
                  ),
                )
              else if (!_loader.loading &&
                  !_loader.failed &&
                  selectedMeasureId != null &&
                  menuPosition != null)
                Positioned.fill(
                  child: ArchitectRadialMenu(
                    center: menuPosition,
                    availableOnly: true,
                    settings: _spotRadialMenuSettings(l10n),
                    items: [
                      ArchitectRadialMenuItem(
                        action: BimEditAction.delete,
                        icon: BimEditActions.icon(BimEditAction.delete),
                        label: BimEditActions.contextLabel(
                          BimEditAction.delete,
                          l10n,
                        ),
                        color: Colors.redAccent,
                      ),
                    ],
                    onActionSelected: (action) {
                      setState(() {
                        _menuPosition = null;
                        if (action == BimEditAction.delete) {
                          _measurements.removeWhere(
                            (m) => m.id == selectedMeasureId,
                          );
                          _selectedMeasureId = null;
                          if (_measurements.isEmpty) {
                            _measureStart = null;
                            _measureEnd = null;
                          }
                        }
                      });
                    },
                    onDismiss: () => setState(() => _menuPosition = null),
                  ),
                )
              else if (!_loader.loading &&
                  !_loader.failed &&
                  selectedId != null &&
                  menuPosition != null &&
                  (widget.onProperties != null ||
                      canDeleteDecorative ||
                      (_isTerrainSelected && _hasSpotZActions)))
                Positioned.fill(
                  child: ArchitectRadialMenu(
                    center: menuPosition,
                    availableOnly: true,
                    settings: _isTerrainSelected
                        ? _spotRadialMenuSettings(l10n)
                        : null,
                    items: [
                      if (widget.onProperties != null)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.properties,
                          icon: BimEditActions.contextIcon(
                            BimEditAction.properties,
                          ),
                          label: canDeleteDecorative
                              ? l10n.commandIconEdit
                              : BimEditActions.contextLabel(BimEditAction.properties, l10n),
                          color: const Color(0xFFB388FF),
                        ),
                      if (_isTerrainSelected && _hasSpotZActions)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.edit,
                          icon: AppIconId.locationEdit,
                          label: l10n.architectTerrainModeSpot,
                          color: const Color(0xFF00E5FF),
                        ),
                      if (canDeleteDecorative &&
                          widget.onTransformDecorative != null)
                        for (final action in [
                          BimEditAction.rotate,
                          BimEditAction.mirrorMove,
                        ])
                          ArchitectRadialMenuItem(
                            action: action,
                            icon: BimEditActions.contextIcon(action),
                            label: BimEditActions.contextLabel(action, l10n),
                            color: const Color(0xFF00E5FF),
                          ),
                      if (canDeleteDecorative)
                        ArchitectRadialMenuItem(
                          action: BimEditAction.delete,
                          icon: BimEditActions.contextIcon(
                            BimEditAction.delete,
                          ),
                          label: BimEditActions.contextLabel(
                            BimEditAction.delete,
                            l10n,
                          ),
                          color: Theme.of(context).colorScheme.error,
                        ),
                    ],
                    onActionSelected: (action) {
                      setState(() => _menuPosition = null);
                      if (action == BimEditAction.delete &&
                          canDeleteDecorative) {
                        widget.onDeleteDecorative?.call(selectedId);
                      } else if (action == BimEditAction.rotate ||
                          action == BimEditAction.mirrorMove) {
                        widget.onTransformDecorative?.call(
                          selectedId,
                          rotate: action == BimEditAction.rotate,
                        );
                      } else if (action == BimEditAction.edit &&
                          _isTerrainSelected) {
                        setState(() => _placementTool = _PlacementTool.spotZ);
                      } else {
                        widget.onProperties?.call(selectedId);
                      }
                    },
                    onDismiss: () => setState(() => _menuPosition = null),
                  ),
                ),
            ],
          ),
        );
      },
    );
    if (widget.selectionSettingsBuilder == null) return viewport;
    return Column(
      children: [
        Expanded(child: viewport),
        ?settings,
      ],
    );
  }
}
