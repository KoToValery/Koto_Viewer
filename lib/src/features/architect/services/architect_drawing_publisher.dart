import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../models/architect_elements.dart';
import '../models/architect_project.dart';
import '../rendering/architect_2d_painter.dart';
import '../rendering/architect_vector_scene.dart';
import '../rendering/architect_elements_painter_helper.dart';
import '../rendering/architect_wall_layers.dart';
import '../../dxf_viewer/models/dxf_models.dart';
import '../../bim_projects/models/bim_coordinate_frame.dart';
import '../widgets/architect_building_sections_screen.dart';
import '../widgets/architect_elevations_screen.dart';
import 'architect_building_section.dart';
import 'architect_building_elevation.dart';
import 'architect_cad_entity_visibility.dart';
import 'architect_workspace_view_controller.dart';

class ArchitectPublicationSources {
  final Map<String, DxfDocument> underlays;
  final Map<String, bool> visibility;
  final BimCoordinateFrame frame;
  const ArchitectPublicationSources({
    this.underlays = const {},
    this.visibility = const {},
    this.frame = const BimCoordinateFrame(),
  });
}

/// Shared scene generation for the working print preview, sheet and PDF.
class ArchitectDrawingPublisher {
  static final _cache = Expando<Map<String, ArchitectVectorScene>>();
  static final _geometry = Expando<_PublicationGeometry>();

  static _PublicationGeometry _physical(ArchitectProject p) =>
      _geometry[p] ??= _PublicationGeometry();

  static ArchitectWallLayers _wallLayers(ArchitectProject p, String storeyId) {
    final cache = _physical(p);
    return cache.wallLayers.putIfAbsent(storeyId, () {
      cache.builds++;
      // Keep the selected physical project alive with its layers. Annotation
      // visibility and scale only belong to the separate painter snapshot.
      final selected = p.activeStoreyId == storeyId
          ? p
          : p.copyWith(activeStoreyId: storeyId);
      cache.storeyProjects[storeyId] = selected;
      return ArchitectWallLayers.forProject(selected);
    });
  }

  static ArchitectBuildingSection _section(ArchitectProject p, String id) {
    final cache = _physical(p);
    return cache.sections.putIfAbsent(id, () {
      cache.builds++;
      final cut = p.sections.firstWhere((s) => s.id == id);
      return ArchitectBuildingSection.build(p, cut).forView(cut);
    });
  }

  static ArchitectBuildingElevation _elevation(ArchitectProject p, String id) {
    final cache = _physical(p);
    return cache.elevations.putIfAbsent(id, () {
      cache.builds++;
      return ArchitectBuildingElevation.build(
        p,
        p.elevations.firstWhere((s) => s.id == id),
      );
    });
  }

  @visibleForTesting
  static Object? debugPhysicalGeometry(
    ArchitectProject p,
    ArchitectSavedDrawing drawing,
  ) => switch (drawing.kind) {
    ArchitectDrawingKind.plan => _geometry[p]?.wallLayers[drawing.sourceId],
    ArchitectDrawingKind.section => _geometry[p]?.sections[drawing.sourceId],
    ArchitectDrawingKind.elevation =>
      _geometry[p]?.elevations[drawing.sourceId],
  };

  @visibleForTesting
  static int debugPhysicalGeometryBuilds(ArchitectProject p) =>
      _geometry[p]?.builds ?? 0;

  /// Source inputs are immutable model values. Paper-only document edits do not
  /// invalidate expensive drawing scenes; geometry and annotation edits do.
  static Object sourceRevision(ArchitectProject p) => (
    p.id,
    p.name,
    p.units,
    p.distanceDecimals,
    p.levelUnits,
    p.levelDecimals,
    p.dimensionScale,
    p.storeys,
    p.activeStoreyId,
    p.gridAxes,
    p.wallTypes,
    p.lineStyles,
    p.hatchPatterns,
    p.openingStyles,
    p.slabAssemblies,
    p.sections,
    p.sectionVisibility,
    p.elevations,
    p.layers,
    p.elementLayers,
    p.northSymbol,
    p.slabCompositionNumbers,
    p.existingTerrain,
    p.proposedTerrain,
    p.cadUnderlays,
    p.technicalCadUnderlays,
    p.document.viewScales,
    p.document.profileMm,
    p.document.overrideMm,
  );

  /// Map insertion order must not change which publication scene is reused.
  static String visibilityKey(Map<String, bool> visibility) {
    final keys = visibility.keys.toList()..sort();
    return jsonEncode([
      for (final key in keys) [key, visibility[key]],
    ]);
  }

  static String sceneKey(
    ArchitectSavedDrawing drawing,
    int denominator,
    AppLocalizations l, {
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
    double viewRotationRad = 0.0,
    Map<String, double> placementTextMm = const {},
  }) => jsonEncode([
    drawing.id,
    drawing.sourceKey,
    drawing.roof,
    drawing.sitePlan,
    drawing.ceilingPlan,
    denominator,
    l.localeName,
    visibilityKey(drawing.visibility),
    [
      for (final key in (placementTextMm.keys.toList()..sort()))
        [key, placementTextMm[key]],
    ],
    Object.hashAll(
      sources.underlays.entries.map((e) => Object.hash(e.key, identityHashCode(e.value))),
    ),
    sources.frame.hashCode,
    visibilityKey(sources.visibility),
    (viewRotationRad * 1e5).round(),
  ]);
  static bool hasSource(ArchitectProject p, ArchitectSavedDrawing drawing) =>
      switch (drawing.kind) {
        ArchitectDrawingKind.plan => p.storeys.any(
          (s) => s.id == drawing.sourceId,
        ),
        ArchitectDrawingKind.section => p.sections.any(
          (s) => s.id == drawing.sourceId,
        ),
        ArchitectDrawingKind.elevation => p.elevations.any(
          (s) => s.id == drawing.sourceId,
        ),
      };

  static bool isSitePlan(
    ArchitectProject project,
    ArchitectSavedDrawing drawing,
  ) =>
      drawing.kind == ArchitectDrawingKind.plan &&
      (drawing.sitePlan || project.siteStorey?.id == drawing.sourceId);

  /// Older drawings used one visibility switch for all manually placed text.
  static bool isVisible(Map<String, bool> visibility, String category) =>
      visibility[category] ??
      (category == 'text' || category == 'leaderNotes'
          ? visibility['annotations']
          : null) ??
      true;

  static ArchitectSavedDrawing forPlacement(
    ArchitectProject project,
    ArchitectSavedDrawing drawing,
    Map<String, bool> overrides,
  ) => drawing.copyWith(
    visibility: {
      if (drawing.kind == ArchitectDrawingKind.plan) 'facadeLines': false,
      if (isSitePlan(project, drawing)) ...{
        'siteClearances': false,
        'parcelArea': false,
      },
      ...drawing.visibility,
      ...overrides,
    },
  );

  static List<ArchitectAnnotation> _visibleAnnotations(
    List<ArchitectAnnotation> annotations,
    Map<String, bool> visibility,
  ) => [
    for (final annotation in annotations)
      if (isVisible(visibility, annotation.hasLeader ? 'leaderNotes' : 'text'))
        annotation,
  ];

  static ArchitectVectorScene build(
    ArchitectProject p,
    ArchitectSavedDrawing drawing,
    int denominator,
    AppLocalizations l, {
    ArchitectPublicationSources sources = const ArchitectPublicationSources(),
    double viewRotationRad = 0.0,
    Map<String, double> placementTextMm = const {},
  }) {
    if (denominator <= 0) throw ArgumentError.value(denominator, 'denominator');
    if (!hasSource(p, drawing)) {
      throw StateError('Missing drawing source: ${drawing.id}');
    }
    final key = sceneKey(
      drawing,
      denominator,
      l,
      sources: sources,
      viewRotationRad: viewRotationRad,
      placementTextMm: placementTextMm,
    );
    final cache = _cache[p] ??= {};
    if (cache.containsKey(key)) return cache[key]!;
    final scope = ArchitectTextScope(
      p.document,
      drawing.sourceKey,
      denominator,
      8000 / denominator,
      units: p.units,
      decimals: p.distanceDecimals,
      levelUnits: p.levelUnits,
      levelDecimals: p.levelDecimals,
      publication: true,
      placementTextMm: placementTextMm,
      viewRotationRad: viewRotationRad,
    );
    final ids = <String>{};
    void collect(Object? value) {
      if (value is Map) {
        if (value['id'] is String) ids.add(value['id'] as String);
        for (final v in value.values) {
          collect(v);
        }
      }
      if (value is List) {
        for (final v in value) {
          collect(v);
        }
      }
    }

    collect(p.toJson()['storeys']);
    final canvas = ArchitectVectorCanvas(sourceIds: ids);
    final hasLayerOverrides = drawing.visibility.keys.any(
      (k) => k.startsWith('layer:'),
    );
    final effectiveProject = hasLayerOverrides
        ? p.copyWith(
            layers: [
              for (final layer in p.effectiveLayers)
                layer.copyWith(
                  visible:
                      drawing.visibility['layer:${layer.id}'] ?? layer.visible,
                ),
            ],
          )
        : p;
    scope.run(() {
      final scaled = effectiveProject.copyWith(
        gridAxes: drawing.visibility['axes'] == false
            ? []
            : effectiveProject.gridAxes,
        dimensionScale: ArchitectDimensionScale.forDenominator(denominator),
      );
      if (drawing.kind == ArchitectDrawingKind.plan) {
        var plan = scaled.copyWith(activeStoreyId: drawing.sourceId);
        final s = plan.activeStorey;
        final visible = drawing.visibility;
        if (!isVisible(visible, 'facadeLines')) {
          plan = plan.copyWith(elevations: const []);
        }
        plan = plan.updateActiveStorey(
          s.copyWith(
            zones: visible['zones'] == false ? [] : s.zones,
            dimensions: visible['dimensions'] == false ? [] : s.dimensions,
            annotations: _visibleAnnotations(s.annotations, visible),
            elevationMarkers: visible['markers'] == false
                ? []
                : s.elevationMarkers,
          ),
        );
        if (visible['axes'] == false) plan = plan.copyWith(gridAxes: []);
        canvas.scale(1000 / denominator);
        final cadList = plan.effectiveCadUnderlaysForStorey(drawing.sourceId);
        final ownerId = plan.effectiveCadUnderlayOwnerId(drawing.sourceId);
        final layerOn =
            drawing.visibility['underlay'] != false &&
            effectiveProject.isLayerVisible(ArchitectLayer.cadUnderlayLayerId);
        void paintPlanCad(DxfDocument underlayDoc, ArchitectCadUnderlayConfig? cad) {
          final frame = cad?.frame(sources.frame) ?? sources.frame;
          canvas.save();
          if (cad?.hasActiveMask == true) {
            canvas.clipPath(Path()..addPolygon(cad!.maskPolygon!, true));
          }
          canvas.rotate(frame.rotationRadians);
          canvas.scale(
            1 / frame.unitsPerMeter,
            (frame.invertY ? -1 : 1) / frame.unitsPerMeter,
          );
          ArchitectElementsPainterHelper.drawUnderlay(
            canvas: canvas,
            underlayDoc: cad != null
                ? ArchitectCadEntityVisibility.visible(underlayDoc, cad.siteHiddenEntities)
                : underlayDoc,
            zoomScale: scope.renderScale / frame.unitsPerMeter,
            // Subtract geodetic offsets before constructing float32 paths.
            sourceOrigin: frame.origin,
            layerVisibility: {
              ...sources.visibility,
              ...?cad?.layerOverrides,
              for (final e in drawing.visibility.entries.where(
                (e) => e.key.startsWith('cad:'),
              ))
                e.key.substring(4): e.value,
            },
          );
          canvas.restore();
        }
        if (layerOn) {
          if (cadList.isEmpty) {
            final fallbackDoc =
                sources.underlays[ownerId ?? drawing.sourceId] ??
                sources.underlays[drawing.sourceId];
            if (fallbackDoc != null) {
              paintPlanCad(fallbackDoc, null);
            }
          } else {
            for (final cad in cadList) {
              if (!cad.visible) continue;
              final doc =
                  sources.underlays[cad.effectiveId] ??
                  sources.underlays[cad.storeyId] ??
                  (ownerId != null ? sources.underlays[ownerId] : null);
              if (doc != null) {
                paintPlanCad(doc, cad);
              }
            }
          }
        }
        final wallLayers = hasLayerOverrides
            ? ArchitectWallLayers.forProject(
                plan.updateActiveStorey(
                  plan.activeStorey.copyWith(
                    walls: [
                      for (final w in plan.activeStorey.walls)
                        if (plan.isElementVisible(
                          w.id,
                          ArchitectLayer.wallLayerId,
                        ))
                          w,
                    ],
                  ),
                ),
              )
            : _wallLayers(p, drawing.sourceId);
        Architect2dPainter(
          project: plan,
          publicationWallLayers: wallLayers,
          l10n: l,
          layer: ArchitectPaintLayer.model,
          paintGrid: false,
          planMode: drawing.ceilingPlan
              ? ArchitectPlanMode.ceilingServices
              : ArchitectPlanMode.floor,
          activeTool: ArchitectTool.select,
          zoomScale: scope.renderScale,
          showSiteClearances: isVisible(visible, 'siteClearances'),
          showSiteParcelArea: isVisible(visible, 'parcelArea'),
          showContourLevels: isVisible(visible, 'contourLevels'),
          showSurveyLevels: isVisible(visible, 'surveyLevels'),
          showProjectLevels: isVisible(visible, 'markers'),
        ).paint(canvas, const Size(10000, 10000));
      } else {
        final Rect bounds;
        final CustomPainter painter;
        if (drawing.kind == ArchitectDrawingKind.section) {
          final cut = scaled.sections.firstWhere(
            (s) => s.id == drawing.sourceId,
          );
          final geometry = _section(effectiveProject, drawing.sourceId);
          final data = ArchitectSectionDrawing(
            scaled,
            cut,
            geometry,
            l,
            const ColorScheme.light(),
            null,
            'ArchitectNoto',
          );
          bounds = data.bounds;
          painter = ArchitectBuildingSectionPainter(
            data,
            bounds.center,
            scope.renderScale,
          );
        } else {
          final view = scaled.elevations.firstWhere(
            (s) => s.id == drawing.sourceId,
          );
          final geometry = _elevation(effectiveProject, view.id);
          bounds = geometry.bounds;
          painter = ArchitectFacadePainter(
            geometry,
            bounds.center,
            scope.renderScale,
            fontFamily: 'ArchitectNoto',
          );
        }
        final side =
            math.max(bounds.width, bounds.height) * scope.renderScale + 1000;
        canvas.translate(
          bounds.center.dx * 1000 / denominator - side / 16,
          -bounds.center.dy * 1000 / denominator - side / 16,
        );
        canvas.scale(1 / 8);
        painter.paint(canvas, Size.square(side));
        // View-local manual dimensions, annotations and markers are already
        // maintained separately from the 3D model; render through the same plan
        // annotation pipeline using the established negative-elevation frame.
        final manual = drawing.kind == ArchitectDrawingKind.section
            ? scaled.sections
                  .firstWhere((s) => s.id == drawing.sourceId)
                  .drawing
                  .reflectedHorizontally(
                    scaled.sections
                        .firstWhere((s) => s.id == drawing.sourceId)
                        .length,
                  )
            : scaled.elevations
                  .firstWhere((s) => s.id == drawing.sourceId)
                  .drawing;
        final overlay = scaled.copyWith(
          activeStoreyId: 'publication',
          storeys: [
            ArchitectStorey(
              id: 'publication',
              name: '',
              dimensions: drawing.visibility['dimensions'] == false
                  ? []
                  : manual.dimensions,
              annotations: _visibleAnnotations(
                manual.annotations,
                drawing.visibility,
              ),
              elevationMarkers: drawing.visibility['markers'] == false
                  ? []
                  : manual.elevationMarkers,
              cadPrimitives: manual.cadPrimitives,
            ),
          ],
          gridAxes: [],
          sections: [],
          elevations: [],
          clearNorthSymbol: true,
        );
        final overlayCanvas = ArchitectVectorCanvas(sourceIds: ids)
          ..scale(1000 / denominator);
        Architect2dPainter(
          project: overlay,
          l10n: l,
          layer: ArchitectPaintLayer.model,
          paintGrid: false,
          activeTool: ArchitectTool.select,
          zoomScale: scope.renderScale,
        ).paint(overlayCanvas, const Size(10000, 10000));
        canvas.operations.addAll(overlayCanvas.operations);
      }
    });
    return cache[key] = ArchitectVectorScene(
      List.unmodifiable(canvas.operations),
      denominator,
    );
  }
}

/// Weakly owned by the immutable source project, independent of paper scale.
class _PublicationGeometry {
  final wallLayers = <String, ArchitectWallLayers>{};
  final storeyProjects = <String, ArchitectProject>{};
  final sections = <String, ArchitectBuildingSection>{};
  final elevations = <String, ArchitectBuildingElevation>{};
  int builds = 0;
}

class ArchitectStyledPainter extends CustomPainter {
  final CustomPainter inner;
  final ArchitectTextScope scope;
  ArchitectStyledPainter(this.inner, this.scope) : super(repaint: inner);
  @override
  void paint(Canvas canvas, Size size) =>
      scope.run(() => inner.paint(canvas, size));
  @override
  bool shouldRepaint(covariant ArchitectStyledPainter oldDelegate) => true;
}
