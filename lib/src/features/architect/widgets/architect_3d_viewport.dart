import 'package:kotoview/src/core/icons/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/l10n/l10n_extensions.dart';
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
import '../services/architect_projection_loader.dart';
import 'architect_projection_status.dart';
import 'architect_radial_menu.dart';

/// Caches the architectural scene independently of workspace and camera builds.
class Architect3dViewport extends StatefulWidget {
  final ArchitectProject project;
  final Cad3DController controller;
  final VoidCallback? onBackToPlan;
  final ValueChanged<String>? onProperties;
  final Widget? Function(String elementId)? selectionSettingsBuilder;
  final void Function(Offset position, double elevation)? onPlaceLevel;
  const Architect3dViewport({
    super.key,
    required this.project,
    required this.controller,
    this.onBackToPlan,
    this.onProperties,
    this.selectionSettingsBuilder,
    this.onPlaceLevel,
  });

  @override
  State<Architect3dViewport> createState() => _Architect3dViewportState();
}

typedef _Scene = ({Mesh3D mesh, Map<Triangle3D, String> sources});

enum _PlacementTool { measure, level }

class _Architect3dViewportState extends State<Architect3dViewport> {
  static const _selectionColor = Color(0xFF007CC4);
  _Scene? _scene;
  Mesh3D? _highlightedMesh;
  Set<Triangle3D> _highlightedTriangles = const {};
  String? _selectedId;
  Offset? _menuPosition;
  _PlacementTool? _placementTool;
  Vector3? _measureStart;
  Vector3? _measureEnd;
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

  void _togglePlacement(_PlacementTool tool) {
    setState(() {
      _placementTool = _placementTool == tool ? null : tool;
      _selectedId = null;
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
      }
    });
  }

  void _placeLevel(Vector3 point) =>
      widget.onPlaceLevel?.call(Offset(point.x, point.y), point.z);

  void _pick(Offset position, Cad3DPickRay? ray) {
    final scene = _scene;
    if (scene == null || _loader.loading || _loader.failed) return;
    final hit = ray?.firstHit(
      scene.mesh.triangles,
      twoSided:
          _shading == Cad3DShadingMode.wireframe ||
          _shading == Cad3DShadingMode.xray,
    );
    final id = scene.sources[hit?.triangle];
    setState(() {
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
    final menuPosition = _menuPosition;
    final settings = selectedId == null
        ? null
        : widget.selectionSettingsBuilder?.call(selectedId);
    final measureStart = _measureStart;
    final measureEnd = _measureEnd;
    final measuring = _placementTool == _PlacementTool.measure;
    final String? measureStatus = !measuring
        ? null
        : measureStart == null
        ? l10n.cad3dFirstPoint
        : measureEnd == null
        ? l10n.cad3dSecondPoint
        : widget.project.formatLength(measureStart.distanceTo(measureEnd));
    final viewport = Stack(
      children: [
        if (mesh != null)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _loader.loading || _loader.failed,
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
                  null => null,
                },
                annotationPainter:
                    measureStart == null &&
                        widget.project.elevationMarkers3d.isEmpty
                    ? null
                    : (projection) => Architect3dAnnotationPainter(
                        projection: projection,
                        project: widget.project,
                        start: measureStart,
                        end: measureEnd,
                      ),
                precisionTouchPicking: compactTouch,
                selectedTriangles: _highlightedTriangles,
                selectionColor: _selectionColor,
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
                  onPressed: () => _togglePlacement(_PlacementTool.measure),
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
                    onPressed: () => _togglePlacement(_PlacementTool.level),
                    icon: const AppIcon(AppIconId.level),
                    selectedIcon: AppIcon(
                      AppIconId.level,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (measureStatus != null)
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
                    measureStatus,
                    key: const ValueKey('architect-3d-measure-status'),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: const Color(0xff212121),
                    ),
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
            selectedId != null &&
            menuPosition != null &&
            widget.onProperties != null)
          Positioned.fill(
            child: ArchitectRadialMenu(
              center: menuPosition,
              availableOnly: true,
              items: [
                ArchitectRadialMenuItem(
                  action: BimEditAction.properties,
                  icon: BimEditActions.contextIcon(BimEditAction.properties),
                  label: BimEditActions.contextLabel(
                    BimEditAction.properties,
                    l10n,
                  ),
                  color: const Color(0xFFB388FF),
                ),
              ],
              onActionSelected: (_) {
                setState(() => _menuPosition = null);
                widget.onProperties?.call(selectedId);
              },
              onDismiss: () => setState(() => _menuPosition = null),
            ),
          ),
      ],
    );
    if (widget.selectionSettingsBuilder == null) return viewport;
    return Column(
      children: [
        Expanded(child: viewport),
        if (settings != null) settings,
      ],
    );
  }
}
