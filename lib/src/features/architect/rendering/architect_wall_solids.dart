import '../services/architect_roof_junctions.dart';
import '../services/architect_section_junctions.dart';
import 'dart:ui';
import 'package:flutter/foundation.dart' show compute;
import 'dart:math' as math;
import '../services/architect_slab_geometry.dart';
import '../services/architect_roof_geometry.dart';
import '../services/architect_roof_ridge_beams.dart';
import 'architect_vertical_clip.dart';
import '../../dxf_3d_viewer/models/mesh_3d.dart';
import '../models/architect_project.dart';
import '../models/architect_wall.dart';
import '../models/architect_wall_type.dart';
import 'architect_path_solid.dart';
import 'architect_wall_layers.dart';
import 'architect_special_wall_geometry.dart';
import 'architect_mesh_boolean.dart';

class ArchitectWallSolid {
  final ArchitectWall wall;
  final ArchitectMaterialLayer layer;
  final Path path;
  final double bottom, top;
  final List<Triangle3D> triangles;
  final String? componentId;
  const ArchitectWallSolid(
    this.wall,
    this.layer,
    this.path,
    this.bottom,
    this.top,
    this.triangles, {
    this.componentId,
  });
}

/// The plan's material ownership is extruded between actual vertical events.
/// Shared material volumes never overlap at L/T/X junctions.
class ArchitectWallSolids {
  static final _cache =
      Expando<
        Map<(ArchitectStorey, String, String), List<ArchitectWallSolid>>
      >();
  static final _shells = Expando<List<List<Triangle3D>>>();

  static String _openingKey(Set<String> ids) =>
      (ids.toList()..sort()).join('\u0000');

  static Future<List<ArchitectWallSolid>> buildAsync(
    ArchitectStorey storey,
    ArchitectProject project, {
    Set<String> suppressedOpeningIds = const {},
    Set<String>? specialSuppressedOpeningIds,
    bool prepareShell = false,
  }) async {
    await ArchitectSpecialWallGeometry.buildAsync(
      storey,
      project: project,
      suppressedOpeningIds: specialSuppressedOpeningIds ?? suppressedOpeningIds,
    );
    final solids = build(
      storey,
      project.wallTypes,
      project: project,
      suppressedOpeningIds: suppressedOpeningIds,
      specialSuppressedOpeningIds: specialSuppressedOpeningIds,
    );
    if (prepareShell && _shells[solids] == null) {
      final components = [
        for (final solid in solids)
          if (solid.componentId != null) solid.triangles,
      ];
      if (components.isNotEmpty) {
        _shells[solids] = await compute(
          ArchitectMeshBoolean.exposedSurfaces,
          components,
          debugLabel: 'architectural-wall-surfaces',
        );
      }
    }
    return solids;
  }

  static List<List<Triangle3D>> constructionShell(
    List<ArchitectWallSolid> solids,
  ) => _shells[solids] ??= ArchitectMeshBoolean.exposedSurfaces([
    for (final solid in solids)
      if (solid.componentId != null) solid.triangles,
  ]);
  static List<ArchitectWallSolid> build(
    ArchitectStorey storey,
    List<ArchitectWallType> types, {
    ArchitectProject? project,
    Set<String> suppressedOpeningIds = const {},
    Set<String>? specialSuppressedOpeningIds,
  }) {
    final cacheable = project != null && identical(types, project.wallTypes);
    final key = (
      storey,
      _openingKey(suppressedOpeningIds),
      _openingKey(specialSuppressedOpeningIds ?? suppressedOpeningIds),
    );
    if (cacheable) {
      final cached = _cache[project]?[key];
      if (cached != null) return cached;
    }
    final roofFloors = [
      storey,
      if (project != null)
        for (final floor in project.storeys)
          if (floor.id != storey.id &&
              floor.roofs.isNotEmpty &&
              ArchitectRoofGeometry.supportingWallStorey(project, floor)?.id ==
                  storey.id)
            floor,
    ];
    final roofEnvelopes = [
      for (final floor in roofFloors)
        for (final roof in floor.roofs) (floor, roof),
    ];
    final ridgeBearings = [
      for (final floor in roofFloors)
        for (final beam in ArchitectRoofRidgeBeam.build(
          floor,
          project: project,
        ))
          ...beam.bearings(floor, storey),
    ];
    final nominalTops = {
      for (final w in storey.walls)
        w.id:
            storey.elevation +
            w.baseOffset +
            (w.railing == null
                ? (w.isSlopedTop
                    ? math.max(w.height, w.endHeight!)
                    : w.effectiveHeight(storey.height))
                : w.solidBodyHeight),
    };
    final walls = [
      for (final original in storey.walls)
        if (!original.system.isSpecial && original.hasSolidWallBody)
          () {
            final w = original.solidBodyWall!;
            var height = w.effectiveHeight(storey.height);
            if (w.followStoreyHeight && !w.isParapet && w.clipToRoof) {
              for (final (floor, roof) in roofEnvelopes) {
                for (final point in roof.points) {
                  height = math.max(
                    height,
                    floor.elevation +
                        roof.undersideElevationAt(point) -
                        storey.elevation -
                        w.baseOffset,
                  );
                }
              }
            }
            return w.copyWith(height: height, followStoreyHeight: false);
          }(),
    ];
    var roofFootprint = Path();
    for (final (floor, roof) in roofEnvelopes) {
      roofFootprint = Path.combine(
        PathOperation.union,
        roofFootprint,
        ArchitectRoofJunctions.of(floor, project: project).footprint(roof),
      );
    }
    final slabs = <(Path, SlabLayerSurface)>[];
    if (project != null) {
      for (final floor in project.storeys) {
        for (final slab in floor.slabs) {
          var path = Path()..addPolygon(slab.polygon, true);
          for (final opening in ArchitectSlabGeometry.openingsFor(floor, project)) {
            path = Path.combine(
              PathOperation.difference,
              path,
              Path()..addPolygon(opening.boundary, true),
            );
          }
          final effectiveAssembly =
              ArchitectSectionJunctions.resolveEffectiveSlabAssembly(
                project,
                floor,
                slab,
              );
          for (final surface in ArchitectSlabGeometry.surfaces(
            project,
            floor,
            slab,
            assemblyOverride: effectiveAssembly,
          )) {
            slabs.add((path, surface));
          }
        }
      }
    }
    final breaks = <double>{};
    for (final wall in walls) {
      final bottom = storey.elevation + wall.baseOffset,
          top = bottom +
              (wall.isSlopedTop
                  ? math.max(wall.height, wall.endHeight!)
                  : wall.height);
      breaks.addAll([bottom, top]);
      if (!roofFootprint.getBounds().isEmpty) {
        final outsideRoof = Path.combine(
          PathOperation.difference,
          Path()..addPolygon(wall.polygonCorners, true),
          roofFootprint,
        );
        if (!outsideRoof.getBounds().isEmpty) {
          breaks.add(nominalTops[wall.id]!);
        }
      }
      if (wall.coreMaterial == WallCoreMaterial.brick ||
          wall.coreMaterial == WallCoreMaterial.aeratedConcrete) {
        final wallH = nominalTops[wall.id]! - bottom;
        if (wallH > 3.00) {
          var step = 1;
          while (true) {
            final zBeltBot = bottom + step * 3.00;
            final zBeltTop = zBeltBot + 0.20;
            if (bottom + wallH - zBeltTop < 0.40) break;
            breaks.add(zBeltBot);
            breaks.add(zBeltTop);
            step++;
          }
        }
      }
      if (wall.plinth.enabled) {
        for (final z in [
          wall.plinth.baseElevation,
          wall.plinth.baseElevation + wall.plinth.height,
        ]) {
          if (z > bottom && z < top) breaks.add(z);
        }
      }
      for (final op in [
        ...wall.doors
            .where((o) => !suppressedOpeningIds.contains(o.id))
            .map((o) => (o.sillHeight, o.height)),
        ...wall.windows
            .where((o) => !suppressedOpeningIds.contains(o.id))
            .map((o) => (o.sillHeight, o.height)),
      ]) {
        for (final z in [bottom + op.$1, bottom + op.$1 + op.$2]) {
          if (z > bottom && z < top) breaks.add(z);
        }
      }
    }
    final levels = breaks.toList()..sort(), result = <ArchitectWallSolid>[];
    for (var i = 0; i + 1 < levels.length; i++) {
      final bottom = levels[i], top = levels[i + 1], mid = (bottom + top) / 2;
      if (top - bottom < 1e-8) continue;
      final active = [
        for (final w in walls)
          if (mid > storey.elevation + w.baseOffset &&
              mid < storey.elevation + w.baseOffset + w.height)
            w.copyWith(cutDisplayMode: ArchitectCutDisplayMode.cut),
      ];
      final layers = ArchitectWallLayers.build(
        active,
        types,
        storeyElevation: storey.elevation,
        cutPlaneHeight: mid - storey.elevation,
      );
      final holes = <String, Path>{};
      for (final w in active) {
        final path = w.openingCutoutAt(
          mid - storey.elevation - w.baseOffset,
          suppressedOpeningIds: suppressedOpeningIds,
        );
        holes[w.id] = path;
      }
      for (final region in layers.materials) {
        final path = Path.combine(
          PathOperation.difference,
          region.path,
          holes[region.wall.id]!,
        );
        if (path.getBounds().isEmpty) continue;
        final wall = region.wall, plinth = wall.plinth;
        var footprint = path;
        if (mid > nominalTops[wall.id]! + .000001) {
          footprint = Path.combine(
            PathOperation.intersect,
            footprint,
            roofFootprint,
          );
        }

        final resolvedLayers = wall.resolvedLayers;
        final firstCoreIdx = resolvedLayers.indexWhere(
          (l) => l.role == ArchitectLayerRole.core,
        );
        final layerIdx = resolvedLayers.indexWhere(
          (l) => l.id == region.layer.id,
        );
        final isCoreLayer = region.layer.role == ArchitectLayerRole.core;
        final isExteriorLayer =
            wall.isExterior &&
            ((firstCoreIdx > 0 && layerIdx >= 0 && layerIdx < firstCoreIdx) ||
                region.layer.role == ArchitectLayerRole.insulation);

        var parts = [
          ArchitectVerticalPart(
            footprint,
            (_) => bottom,
            wall.isSlopedTop
                ? (p) =>
                    storey.elevation +
                    wall.baseOffset +
                    wall.heightAtPoint(p)
                : (_) => top,
          ),
        ];
        for (final (outline, surface) in slabs) {
          if (surface.layer.id != 'core' && (isCoreLayer || isExteriorLayer)) {
            continue;
          }
          if (surface.layer.id == 'core' && isExteriorLayer) {
            final cantileversOutside = [0.25, 0.5, 0.75].any(
              (t) => outline.contains(
                wall.centerPointAt(t) +
                    wall.normalAt(t) *
                        (wall.exteriorSign * (wall.thickness / 2 + 0.08)),
              ),
            );
            if (!cantileversOutside) continue;
          }
          parts = ArchitectVerticalClip.subtract(
            parts,
            outline,
            surface.bottomAt,
            surface.topAt,
          );
        }
        if (wall.clipToRoof) {
          for (final (floor, roof) in roofEnvelopes) {
            parts = ArchitectVerticalClip.subtract(
              parts,
              ArchitectRoofJunctions.of(floor, project: project).footprint(roof),
              (p) => floor.elevation + roof.undersideElevationAt(p),
              (p) => floor.elevation + roof.topElevationAt(p),
              removeAbove: true,
            );
          }
        }
        for (final bearing in ridgeBearings.where(
          (b) => b.wall.id == wall.id,
        )) {
          parts = ArchitectVerticalClip.subtract(
            parts,
            bearing.footprint,
            (_) => bearing.bottom,
            (_) => bearing.beam.top,
            removeAbove: true,
          );
        }
        var effectiveLayer = region.layer;
        var effectiveColor =
            wall.layers.isEmpty && !wall.hasInsulation && !plinth.enabled
            ? const Color(0xFFECEFF1)
            : region.layer.material.color;

        if (isCoreLayer &&
            (wall.coreMaterial == WallCoreMaterial.brick ||
                wall.coreMaterial == WallCoreMaterial.aeratedConcrete)) {
          final wallBot = storey.elevation + wall.baseOffset;
          final wallH = nominalTops[wall.id]! - wallBot;
          if (wallH > 3.00) {
            var step = 1;
            while (true) {
              final zBeltBot = wallBot + step * 3.00;
              final zBeltTop = zBeltBot + 0.20;
              if (wallBot + wallH - zBeltTop < 0.40) break;
              if (mid >= zBeltBot && mid <= zBeltTop) {
                effectiveLayer = effectiveLayer.copyWith(
                  material: ArchitectMaterial.concrete,
                );
                effectiveColor = const Color(0xFFB0BEC5);
                break;
              }
              step++;
            }
          }
        }
        // Each clipped part is a closed solid. Keep it separate so vertical
        // sections do not trace through shared internal faces and lose masonry.
        for (final part in parts) {
          final tris = ArchitectPathSolid.between(
            part.path,
            part.bottom,
            part.top,
            effectiveColor,
            contourTolerance: .0001,
            preserveShortEdges: true,
          );

          final exteriorLayer = wall.resolvedLayers.first;
          // With no explicit render skin, the finish is a surface treatment;
          // it must not turn the insulation or masonry volume into stone.
          if (wall.isExterior &&
              plinth.enabled &&
              mid >= plinth.baseElevation &&
              mid < plinth.baseElevation + plinth.height &&
              region.layer.id == exteriorLayer.id &&
              exteriorLayer.role != ArchitectLayerRole.finish) {
            final plane =
                wall.centerStart + wall.exteriorNormal * (wall.thickness / 2);
            for (var j = 0; j < tris.length; j++) {
              final t = tris[j];
              bool onFace(Vector3 p) {
                if (wall.isCurved) {
                  return ((Offset(p.x, p.y) - wall.arc!.center).distance -
                              (wall.arc!.radius -
                                  wall.arcBulge.sign *
                                      (wall.centerLineOffset +
                                          wall.exteriorSign *
                                              wall.thickness /
                                              2)))
                          .abs() <
                      .0001;
                }
                return ((Offset(p.x, p.y) - plane).dx * wall.exteriorNormal.dx +
                            (Offset(p.x, p.y) - plane).dy *
                                wall.exteriorNormal.dy)
                        .abs() <
                    .00001;
              }

              if ([t.v0, t.v1, t.v2].every(onFace)) {
                tris[j] = Triangle3D(
                  v0: t.v0,
                  v1: t.v1,
                  v2: t.v2,
                  color: plinth.finish.color,
                );
              }
            }
          }
          if (tris.isEmpty) continue;
          result.add(
            ArchitectWallSolid(
              wall,
              effectiveLayer,
              part.path,
              bottom,
              top,
              tris,
            ),
          );
        }
      }
    }
    for (final component in ArchitectSpecialWallGeometry.build(
      storey,
      project: project,
      suppressedOpeningIds: specialSuppressedOpeningIds ?? suppressedOpeningIds,
    )) {
      final bounds = component.bounds;
      result.add(
        ArchitectWallSolid(
          component.wall,
          component.layer,
          component.at((bounds.min.z + bounds.max.z) / 2),
          bounds.min.z,
          bounds.max.z,
          component.triangles,
          componentId: 'construction:${component.wall.id}:${component.id}',
        ),
      );
    }
    if (cacheable) {
      (_cache[project] ??= {})[key] = result;
    }
    return result;
  }
}
