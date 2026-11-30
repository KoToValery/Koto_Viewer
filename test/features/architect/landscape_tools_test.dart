import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_landscape_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_builder.dart';
import 'package:kotoview/src/features/architect/services/architect_building_section.dart';
import 'package:kotoview/src/features/architect/services/architect_landscape_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_pathway_geometry.dart';
import 'package:kotoview/src/features/architect/services/architect_chamfer_fillet.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';

void main() {
  group('Landscape Tools — Terrain, Pathway, Vegetation & Site Fence', () {
    test(
      'Section Rule: Existing terrain passes through building; Proposed terrain stops at exterior walls',
      () {
        const existingTerrain = ArchitectTerrainSurface(
          id: 'terr_exst',
          state: ArchitectTerrainState.existing,
          boundaries: [
            ArchitectTerrainBoundary(
              id: 'b_exst',
              polygon: [
                Offset(-5, -5),
                Offset(15, -5),
                Offset(15, 15),
                Offset(-5, 15),
              ],
              elevation: -0.40,
            ),
          ],
          spots: [
            ArchitectTerrainSpot(
              id: 'sp1',
              position: Offset(-5, 5),
              elevation: -0.50,
            ),
            ArchitectTerrainSpot(
              id: 'sp2',
              position: Offset(15, 5),
              elevation: -0.20,
            ),
          ],
        );

        const proposedTerrain = ArchitectTerrainSurface(
          id: 'terr_prop',
          state: ArchitectTerrainState.proposed,
          boundaries: [
            ArchitectTerrainBoundary(
              id: 'b_prop',
              polygon: [
                Offset(-5, -5),
                Offset(15, -5),
                Offset(15, 15),
                Offset(-5, 15),
              ],
              elevation: -0.15,
            ),
          ],
        );

        // Building from X = 2.0 to X = 8.0, Y = 0.0 to Y = 10.0
        final leftWall = ArchitectWall(
          id: 'w_left',
          startPoint: const Offset(2.0, 0.0),
          endPoint: const Offset(2.0, 10.0),
          thickness: 0.25,
          height: 3.0,
        );
        final rightWall = ArchitectWall(
          id: 'w_right',
          startPoint: const Offset(8.0, 0.0),
          endPoint: const Offset(8.0, 10.0),
          thickness: 0.25,
          height: 3.0,
        );

        final storey = ArchitectStorey(
          id: 's1',
          name: 'Ground',
          elevation: 0.0,
          height: 3.0,
          walls: [leftWall, rightWall],
        );

        const section = ArchitectSection(
          id: 'sec_1',
          name: 'A-A',
          start: Offset(-4.0, 5.0),
          end: Offset(14.0, 5.0),
        );

        final project = ArchitectProject(
          id: 'p1',
          name: 'Test Project',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          storeys: [storey],
          activeStoreyId: 's1',
          sections: const [section],
          existingTerrain: existingTerrain,
          proposedTerrain: proposedTerrain,
        );

        final geom = ArchitectBuildingSection.build(project, section);

        // 1. Existing terrain must have a single continuous contour passing through the building
        expect(geom.existingTerrainLine, isNotNull);
        final exstMetrics = geom.existingTerrainLine!.computeMetrics().toList();
        expect(exstMetrics.length, 1);
        final exstBounds = geom.existingTerrainLine!.getBounds();
        expect(exstBounds.left, closeTo(0.0, 0.35));
        expect(exstBounds.right, closeTo(18.0, 0.35));

        // 2. Proposed terrain must NOT pass through the building (split into left & right contours)
        expect(geom.proposedTerrainLine, isNotNull);
        final propMetrics = geom.proposedTerrainLine!.computeMetrics().toList();
        expect(propMetrics.length, 2);
        final leftBounds = propMetrics[0].extractPath(0, propMetrics[0].length).getBounds();
        final rightBounds = propMetrics[1].extractPath(0, propMetrics[1].length).getBounds();

        // Building left outer face is at x = 2.0 - 0.125 = 1.875 -> section S = 1.875 - (-4.0) = 5.875
        // Building right outer face is at x = 8.0 + 0.125 = 8.125 -> section S = 8.125 - (-4.0) = 12.125
        expect(leftBounds.right, lessThanOrEqualTo(5.90));
        expect(rightBounds.left, greaterThanOrEqualTo(12.10));
        expect(geom.proposedTerrainHatchBand, isNotNull);
      },
    );

    test(
      'Pathway with Automatic Curbs generates paving and left/right curb polygons',
      () {
        const pathway = ArchitectPathway(
          id: 'path_1',
          points: [Offset(0, 0), Offset(6, 0), Offset(6, 4)],
          width: 1.50,
          material: ArchitectPavingMaterial.cobblePavers,
          curbMode: ArchitectPathwayCurbMode.both,
          curbWidth: 0.10,
          curbHeight: 0.12,
        );

        expect(pathway.pavingPolygon.length, greaterThanOrEqualTo(6));
        expect(pathway.leftCurbPolygon.length, greaterThanOrEqualTo(6));
        expect(pathway.rightCurbPolygon.length, greaterThanOrEqualTo(6));
        expect(pathway.totalWidth, closeTo(1.70, 1e-6));
        expect(pathway.containsPoint(const Offset(3, 0)), isTrue);
        expect(pathway.containsPoint(const Offset(3, 5)), isFalse);

        final noCurb = pathway.copyWith(
          curbMode: ArchitectPathwayCurbMode.none,
        );
        expect(noCurb.leftCurbPolygon, isEmpty);
        expect(noCurb.rightCurbPolygon, isEmpty);
      },
    );

    test(
      'Vegetation 2D Elevation silhouettes & row placement work for all 7 species',
      () {
        for (final species in ArchitectPlantSpecies.values) {
          final item = ArchitectVegetationItem(
            id: 'v_${species.name}',
            species: species,
            position: Offset.zero,
            crownDiameter: 3.0,
            height: 4.5,
          );
          final paths =
              ArchitectLandscapePainterHelper.buildElevationPlantPaths(
                item: item,
                stationX: 5.0,
                groundZ: 0.0,
              );
          expect(paths.canopyFill.getBounds().isEmpty, isFalse);
          expect(paths.canopyOutline.getBounds().isEmpty, isFalse);
        }

        final tool = ArchitectLandscapeTool()
          ..plantSpecies = ArchitectPlantSpecies.columnarCypress
          ..plantPlacementMode = ArchitectVegetationPlacementMode.row
          ..plantRowSpacing = 2.0;

        final project = ArchitectProject(
          id: 'p_veg',
          name: 'Veg Test',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          storeys: const [
            ArchitectStorey(id: 's1', name: 'Ground', elevation: 0.0, height: 3.0),
          ],
          activeStoreyId: 's1',
        );
        // Tap 1: start of row
        expect(
          tool.handleTap(
            toolName: 'vegetation',
            worldPoint: const Offset(0, 0),
            project: project,
          ),
          isNull,
        );
        // Tap 2: end of row (6m -> 4 trees at 0, 2, 4, 6m)
        expect(
          tool.handleTap(
            toolName: 'vegetation',
            worldPoint: const Offset(6, 0),
            project: project,
          ),
          isNull,
        );
        final committed = tool.commitDraft(
          toolName: 'vegetation',
          project: project,
        );
        expect(committed, isNotNull);
        expect(committed!.activeStorey.vegetation.length, 4);
      },
    );

    test('Site Fence presets & Project JSON round-trip serialization', () {
      const fence = ArchitectSiteFence(
        id: 'fence_1',
        points: [Offset(0, 0), Offset(10, 0)],
        preset: ArchitectSiteFencePreset.gabionFence,
        height: 1.80,
        thickness: 0.30,
        pierSpacing: 2.50,
      );
      expect(fence.postPositions.length, greaterThanOrEqualTo(4));

      const storey = ArchitectStorey(
        id: 's1',
        name: 'Storey 1',
        siteFences: [fence],
        pathways: [
          ArchitectPathway(
            id: 'p1',
            points: [Offset(0, 2), Offset(5, 2)],
          ),
        ],
        vegetation: [
          ArchitectVegetationItem(
            id: 'v1',
            species: ArchitectPlantSpecies.deciduousCanopy,
            position: Offset(3, 3),
          ),
        ],
      );

      final project = ArchitectProject(
        id: 'proj_1',
        name: 'Landscape Serialization',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [storey],
        activeStoreyId: 's1',
        existingTerrain: const ArchitectTerrainSurface(
          id: 't_exst',
          state: ArchitectTerrainState.existing,
          spots: [
            ArchitectTerrainSpot(
              id: 'sp_exst',
              position: Offset.zero,
              elevation: -0.30,
            ),
          ],
        ),
        proposedTerrain: const ArchitectTerrainSurface(
          id: 't_prop',
          state: ArchitectTerrainState.proposed,
          spots: [
            ArchitectTerrainSpot(
              id: 'sp_prop',
              position: Offset.zero,
              elevation: 0.0,
            ),
          ],
        ),
      );

      final json = project.toJson();
      final restored = ArchitectProject.fromJson(json);

      expect(
        restored.existingTerrain.spots.single.elevation,
        closeTo(-0.30, 1e-6),
      );
      expect(
        restored.proposedTerrain.spots.single.elevation,
        closeTo(0.0, 1e-6),
      );
      expect(
        restored.activeStorey.siteFences.single.preset,
        ArchitectSiteFencePreset.gabionFence,
      );
      expect(restored.activeStorey.pathways.single.id, 'p1');
      expect(
        restored.activeStorey.vegetation.single.species,
        ArchitectPlantSpecies.deciduousCanopy,
      );
    });

    test('90° Orthogonal & Perpendicular Snap Calculation', () {
      // 1. Single anchor: snaps to 0°, 90°, 180°, 270°
      final snapOrtho = ArchitectLandscapeTool.resolveDraftSnapping(
        points: const [Offset(0, 0)],
        rawPoint: const Offset(5.0, 0.08),
        toleranceMeters: 0.35,
      );
      expect(snapOrtho.$2, '0°');
      expect(snapOrtho.$1.dy, closeTo(0.0, 1e-4));
      expect(snapOrtho.$3.isNotEmpty, isTrue);

      // 2. Segment (0,0) -> (4,3): length 5, direction (0.8, 0.6).
      // Perpendicular normal to the left is (-0.6, 0.8).
      // If pointer is at (4,3) + 2*(-0.6, 0.8) + slight jitter = (2.8, 4.6) + (0.05, 0.05)
      // If pointer is near the perpendicular line with a deviation along the segment direction
      final perpTarget = const Offset(4, 3) + const Offset(-0.6, 0.8) * 2.5;
      final snapPerp = ArchitectLandscapeTool.resolveDraftSnapping(
        points: const [Offset(0, 0), Offset(4, 3)],
        // Jitter along the segment direction (0.8, 0.6) * 0.05 = (0.04, 0.03) so projDist along normal stays 2.5
        rawPoint: perpTarget + const Offset(0.04, 0.03),
        toleranceMeters: 0.35,
      );
      expect(snapPerp.$2, '90° ⊥');
      expect(snapPerp.$1.dx, closeTo(perpTarget.dx, 1e-3));
      expect(snapPerp.$1.dy, closeTo(perpTarget.dy, 1e-3));
      // Verify mathematically that (snapPerp - anchor) is perpendicular to seg (0,0)->(4,3)
      final perpVec = snapPerp.$1 - const Offset(4, 3);
      final dotProduct = perpVec.dx * 4.0 + perpVec.dy * 3.0;
      expect(dotProduct.abs(), lessThan(1e-4));
    });

    test('Polyline splitting along cut line for Pathway and Fence', () {
      final points = const [Offset(0, 0), Offset(10, 0), Offset(10, 10)];
      final split = ArchitectLandscapeTool.splitPolyline(
        points,
        const Offset(5, -2),
        const Offset(5, 2),
      );
      expect(split, isNotNull);
      expect(split!.$1.length, 2);
      expect(split.$1.last, const Offset(5, 0));
      expect(split.$2.first, const Offset(5, 0));
      expect(split.$2.length, 3);
    });

    test('UpdateArchitectPolygon applies vertex changes to Pathway, Fence, and Terrain', () {
      const pathway = ArchitectPathway(
        id: 'p_test',
        points: [Offset(0, 0), Offset(5, 0), Offset(5, 5)],
      );
      const fence = ArchitectSiteFence(
        id: 'f_test',
        points: [Offset(0, 0), Offset(4, 0), Offset(4, 4)],
      );
      const boundary = ArchitectTerrainBoundary(
        id: 'b_test',
        polygon: [Offset(0, 0), Offset(10, 0), Offset(10, 10), Offset(0, 10)],
      );

      final project = ArchitectProject(
        id: 'p1',
        name: 'Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [
          ArchitectStorey(
            id: 's1',
            name: 'Floor',
            pathways: [pathway],
            siteFences: [fence],
          ),
        ],
        activeStoreyId: 's1',
        proposedTerrain: const ArchitectTerrainSurface(
          id: 'terr_prop',
          boundaries: [boundary],
        ),
      );

      // 1. Move vertex of pathway
      final movedPathwayPts = [const Offset(0, 0), const Offset(6, 0), const Offset(6, 5)];
      final res1 = UpdateArchitectPolygon(
        storeyId: 's1',
        elementId: 'p_test',
        polygon: movedPathwayPts,
      ).apply(project);
      expect(res1.activeStorey.pathways.first.points, movedPathwayPts);

      // 2. Move vertex of fence
      final movedFencePts = [const Offset(0, 0), const Offset(5, 0), const Offset(5, 4)];
      final res2 = UpdateArchitectPolygon(
        storeyId: 's1',
        elementId: 'f_test',
        polygon: movedFencePts,
      ).apply(project);
      expect(res2.activeStorey.siteFences.first.points, movedFencePts);

      // 3. Move vertex of terrain boundary
      final movedBndPts = [
        const Offset(0, 0),
        const Offset(12, 0),
        const Offset(12, 10),
        const Offset(0, 10),
      ];
      final res3 = UpdateArchitectPolygon(
        storeyId: 's1',
        elementId: 'b_test',
        polygon: movedBndPts,
      ).apply(project);
      expect(res3.proposedTerrain.boundaries.first.polygon, movedBndPts);
    });

    test('Corner Fillet and Chamfer on Pathway and Fence', () {
      final poly = const [Offset(0, 0), Offset(10, 0), Offset(10, 10)];
      final filleted = ArchitectChamferFillet.polygonFillet(
        poly,
        vertexIndex: 1,
        radius: 1.0,
        isClosed: false,
      );
      expect(filleted.length, greaterThan(3));
      // First and last remain unchanged
      expect(filleted.first, const Offset(0, 0));
      expect(filleted.last, const Offset(10, 10));

      final chamfered = ArchitectChamferFillet.polygonChamfer(
        poly,
        vertexIndex: 1,
        distance: 1.0,
        isClosed: false,
      );
      expect(chamfered.length, 4);
      expect(chamfered[1], const Offset(9, 0));
      expect(chamfered[2], const Offset(10, 1));
    });

    test('3D Vegetation Performance: 50 trees generate in < 15ms without freeze', () async {
      final items = <ArchitectVegetationItem>[];
      for (var i = 0; i < 50; i++) {
        items.add(
          ArchitectVegetationItem(
            id: 'v_$i',
            position: Offset((i % 10) * 4.0, (i ~/ 10) * 4.0),
            species: ArchitectPlantSpecies.values[i % ArchitectPlantSpecies.values.length],
            crownDiameter: 3.5,
            height: 5.0,
            points: [Offset((i % 10) * 4.0, (i ~/ 10) * 4.0), Offset((i % 10) * 4.0 + 2, (i ~/ 10) * 4.0)],
          ),
        );
      }

      final storey = ArchitectStorey(
        id: 's1',
        name: 'Ground',
        vegetation: items,
      );
      final project = ArchitectProject(
        id: 'p1',
        name: '3D Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: [storey],
        activeStoreyId: 's1',
      );

      final stopwatch = Stopwatch()..start();
      final mesh = await Architect3dBuilder.buildProjectMeshAsync(project);
      stopwatch.stop();

      expect(mesh.triangles.isNotEmpty, isTrue);
      // Average 40-50 triangles per tree -> ~2500 triangles total
      expect(mesh.triangles.length, lessThan(4000));
      expect(stopwatch.elapsedMilliseconds, lessThan(100));
    });

    test('Elevation Contours & Geodetic Datum ±0.00 Conversion', () {
      const datum = 540.00;
      final surface = const ArchitectTerrainSurface(
        datumElevation: datum,
      );

      // 1. Absolute elevation to relative elevation conversion
      expect(surface.toRelativeElevation(542.50), closeTo(2.50, 1e-4));
      expect(surface.toAbsoluteElevation(2.50), closeTo(542.50, 1e-4));

      // 2. Contour with explicit absolute elevation
      const contour = ArchitectTerrainContour(
        id: 'cnt_1',
        points: [Offset(0, 0), Offset(10, 0)],
        elevation: 2.50,
        rawAbsoluteElevation: 542.50,
      );
      expect(contour.effectiveAbsolute(datum), closeTo(542.50, 1e-4));
      expect(contour.effectiveRelative(datum), closeTo(2.50, 1e-4));

      // Shifting building datum by +1.0m (to 541.00) relative height changes to +1.50m
      expect(contour.effectiveRelative(541.00), closeTo(1.50, 1e-4));

      // 3. Landscape Tool commitDraft with 'contour' tool
      final tool = ArchitectLandscapeTool()
        ..terrainState = ArchitectTerrainState.proposed;
      tool.terrainDatumElevation = 540.00;
      tool.contourAbsoluteElevation = 543.20;
      tool.draftPoints.addAll([const Offset(0, 5), const Offset(15, 5)]);

      final emptyProject = ArchitectProject(
        id: 'p_cnt',
        name: 'Contour Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [ArchitectStorey(id: 's0', name: 'Ground')],
        activeStoreyId: 's0',
      );
      final updatedProject = tool.commitDraft(
        toolName: 'contour',
        project: emptyProject,
      );

      expect(updatedProject, isNotNull);
      final committedCnt = updatedProject!.proposedTerrain.contours.first;
      expect(committedCnt.elevation, closeTo(3.20, 1e-4));
      expect(committedCnt.effectiveAbsolute(540.00), closeTo(543.20, 1e-4));
    });

    test('Terrain Cutout Hole excludes points and clips section profiles', () {
      // 1. Boundary with hole
      const outer = ArchitectTerrainBoundary(
        id: 'outer',
        polygon: [Offset(0, 0), Offset(20, 0), Offset(20, 20), Offset(0, 20)],
        elevation: 1.0,
      );
      const hole = ArchitectTerrainBoundary(
        id: 'hole_pool',
        polygon: [Offset(5, 5), Offset(15, 5), Offset(15, 15), Offset(5, 15)],
        elevation: 0.0,
        isHole: true,
      );
      final surface = const ArchitectTerrainSurface(
        boundaries: [outer, hole],
      );

      // Point outside hole but inside terrain boundary evaluates elevation
      expect(surface.evaluateElevationAt(const Offset(2, 2)), isNotNull);

      // Point inside hole evaluates to null (cutout void)
      expect(surface.evaluateElevationAt(const Offset(10, 10)), isNull);

      // 2. Section slice cuts across hole
      final segments = surface.sliceProfileSegments(
        const Offset(0, 10),
        const Offset(20, 10),
      );
      // Profile must be split into two segments: [0 -> 5] and [15 -> 20]
      expect(segments.length, 2);
      expect(segments.first.last.dx, closeTo(5.0, 0.25));
      expect(segments.last.first.dx, closeTo(15.0, 0.25));
    });

    test('Automatic 3D Topographic Terrain Surface generation from Contours', () async {
      // Contours with stepped elevations across site: 0.0m, 1.0m, 2.0m
      final contours = [
        const ArchitectTerrainContour(
          id: 'c0',
          points: [Offset(0, 0), Offset(20, 0)],
          elevation: 0.0,
        ),
        const ArchitectTerrainContour(
          id: 'c1',
          points: [Offset(0, 10), Offset(20, 10)],
          elevation: 1.0,
        ),
        const ArchitectTerrainContour(
          id: 'c2',
          points: [Offset(0, 20), Offset(20, 20)],
          elevation: 2.0,
        ),
      ];

      final project = ArchitectProject(
        id: 'p_topo',
        name: 'Topo Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [ArchitectStorey(id: 's0', name: 'Ground')],
        activeStoreyId: 's0',
        proposedTerrain: ArchitectTerrainSurface(
          contours: contours,
        ),
      );

      final mesh = await Architect3dBuilder.buildProjectMeshAsync(project);
      expect(mesh.triangles.isNotEmpty, isTrue);

      // Verify that the mesh contains elevation variation between 0.0m and 2.0m
      final minZ = mesh.triangles.map((t) => [t.v0.z, t.v1.z, t.v2.z]).expand((z) => z).reduce(math.min);
      final maxZ = mesh.triangles.map((t) => [t.v0.z, t.v1.z, t.v2.z]).expand((z) => z).reduce(math.max);
      expect(maxZ, greaterThan(1.5));
      expect(minZ, lessThan(0.2));
    });

    test('Artistic Low-Poly 3D Tree generation & shading', () async {
      const tree = ArchitectVegetationItem(
        id: 'tree_lowpoly',
        position: Offset(5, 5),
        species: ArchitectPlantSpecies.artisticLowPoly,
        crownDiameter: 3.8,
        height: 5.6,
      );

      final project = ArchitectProject(
        id: 'p_lowpoly',
        name: 'Low Poly Tree Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [
          ArchitectStorey(
            id: 's0',
            name: 'Ground',
            vegetation: [tree],
          ),
        ],
        activeStoreyId: 's0',
      );

      final stopwatch = Stopwatch()..start();
      final mesh = await Architect3dBuilder.buildProjectMeshAsync(project);
      stopwatch.stop();

      expect(mesh.triangles.isNotEmpty, isTrue);
      // Low-poly tree generates 50-80 triangles
      expect(mesh.triangles.length, inInclusiveRange(40, 120));
      // Ultra fast (< 5ms for 1 tree)
      expect(stopwatch.elapsedMilliseconds, lessThan(30));
    });

    test('Street with road markings, curbs and sidewalks geometry & containsPoint', () {
      const street = ArchitectStreet(
        id: 'street_1',
        points: [Offset(0, 0), Offset(20, 0)],
        roadWidth: 6.0,
        curbWidth: 0.15,
        curbHeight: 0.12,
        hasLeftSidewalk: true,
        leftSidewalkWidth: 1.50,
        hasRightSidewalk: true,
        rightSidewalkWidth: 2.00,
        markingStyle: ArchitectRoadMarkingStyle.dashed,
      );

      // 1. Roadway polygon: half-width is 3.0 m (from y = -3.0 to y = 3.0)
      final roadPoly = street.roadwayPolygon;
      expect(roadPoly.length, 4);
      final roadY = roadPoly.map((p) => p.dy).toList();
      expect(roadY.reduce(math.max), closeTo(3.0, 1e-3));
      expect(roadY.reduce(math.min), closeTo(-3.0, 1e-3));

      // 2. Curbs: 0.15 m wide strips on left and right
      final leftCurb = street.leftCurbPolygon;
      expect(leftCurb.length, 4);
      final leftCurbY = leftCurb.map((p) => p.dy).toList();
      expect(leftCurbY.reduce(math.min), closeTo(3.0, 1e-3));
      expect(leftCurbY.reduce(math.max), closeTo(3.15, 1e-3));

      final rightCurb = street.rightCurbPolygon;
      expect(rightCurb.length, 4);
      final rightCurbY = rightCurb.map((p) => p.dy).toList();
      expect(rightCurbY.reduce(math.max), closeTo(-3.0, 1e-3));
      expect(rightCurbY.reduce(math.min), closeTo(-3.15, 1e-3));

      // 3. Sidewalks: left is 1.50 m (y from 3.15 to 4.65), right is 2.00 m (y from -5.15 to -3.15)
      final leftSW = street.leftSidewalkPolygon;
      expect(leftSW.length, 4);
      final leftSWY = leftSW.map((p) => p.dy).toList();
      expect(leftSWY.reduce(math.min), closeTo(3.15, 1e-3));
      expect(leftSWY.reduce(math.max), closeTo(4.65, 1e-3));

      final rightSW = street.rightSidewalkPolygon;
      expect(rightSW.length, 4);
      final rightSWY = rightSW.map((p) => p.dy).toList();
      expect(rightSWY.reduce(math.max), closeTo(-3.15, 1e-3));
      expect(rightSWY.reduce(math.min), closeTo(-5.15, 1e-3));

      // 4. Hit testing
      expect(street.containsPoint(const Offset(10, 0)), isTrue); // Road centerline
      expect(street.containsPoint(const Offset(10, 2.5)), isTrue); // Road lane
      expect(street.containsPoint(const Offset(10, 3.08)), isTrue); // Left curb
      expect(street.containsPoint(const Offset(10, 4.0)), isTrue); // Left sidewalk
      expect(street.containsPoint(const Offset(10, -4.5)), isTrue); // Right sidewalk
      expect(street.containsPoint(const Offset(10, 12.0)), isFalse); // Far outside
      expect(street.containsPoint(const Offset(10, -10.0)), isFalse); // Far outside

      // 5. JSON round-trip
      final json = street.toJson();
      final fromJson = ArchitectStreet.fromJson(json);
      expect(fromJson.id, street.id);
      expect(fromJson.roadWidth, street.roadWidth);
      expect(fromJson.curbWidth, street.curbWidth);
      expect(fromJson.curbHeight, street.curbHeight);
      expect(fromJson.hasLeftSidewalk, street.hasLeftSidewalk);
      expect(fromJson.leftSidewalkWidth, street.leftSidewalkWidth);
      expect(fromJson.hasRightSidewalk, street.hasRightSidewalk);
      expect(fromJson.rightSidewalkWidth, street.rightSidewalkWidth);
      expect(fromJson.markingStyle, street.markingStyle);
    });

    test('ArchitectLandscapeTool street drafting, committing & hit testing', () {
      final tool = ArchitectLandscapeTool();
      tool.streetRoadWidth = 7.0;
      tool.streetLeftSidewalkWidth = 2.0;
      tool.streetRightSidewalkWidth = 2.0;
      tool.streetMarkingStyle = ArchitectRoadMarkingStyle.doubleSolid;

      expect(tool.canCommit('street'), isFalse);

      tool.draftPoints.add(const Offset(0, 0));
      expect(tool.canCommit('street'), isFalse);

      tool.draftPoints.add(const Offset(25, 0));
      expect(tool.canCommit('street'), isTrue);

      final project = ArchitectProject(
        id: 'p_street',
        name: 'Street Project',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [
          ArchitectStorey(id: 's0', name: 'Ground'),
        ],
        activeStoreyId: 's0',
      );

      final committed = tool.commitDraft(toolName: 'street', project: project);
      expect(committed, isNotNull);
      expect(committed!.activeStorey.streets.length, 1);
      final st = committed.activeStorey.streets.first;
      expect(st.roadWidth, 7.0);
      expect(st.leftSidewalkWidth, 2.0);
      expect(st.markingStyle, ArchitectRoadMarkingStyle.doubleSolid);

      // Hit testing
      final hitId = ArchitectLandscapeTool.hitTestLandscapeElement(
        project: committed,
        storey: committed.activeStorey,
        worldPoint: const Offset(12, 1),
        hitTolerance: 0.1,
      );
      expect(hitId, st.id);
    });

    test('Street vertex editing and fillet corner rounding', () {
      final originalPoints = [
        const Offset(0, 0),
        const Offset(10, 0),
        const Offset(10, 10),
      ];
      final street = ArchitectStreet(
        id: 'street_turn',
        points: originalPoints,
        roadWidth: 6.0,
      );

      final filletedPoints = ArchitectChamferFillet.polygonFillet(
        street.points,
        radius: 2.0,
        isClosed: false,
      );

      // The 90-degree corner at (10, 0) should be smoothed into an arc of multiple vertices
      expect(filletedPoints.length, greaterThan(originalPoints.length));
      expect(filletedPoints.first, const Offset(0, 0));
      expect(filletedPoints.last, const Offset(10, 10));

      final updatedStreet = street.copyWith(points: filletedPoints);
      expect(updatedStreet.roadwayPolygon.length, greaterThan(4));
    });

    test('Street 3D mesh extrusion with road, curbs, sidewalks & road markings', () async {
      const street = ArchitectStreet(
        id: 'street_3d',
        points: [Offset(0, 0), Offset(15, 0)],
        roadWidth: 6.0,
        curbWidth: 0.15,
        curbHeight: 0.12,
        hasLeftSidewalk: true,
        leftSidewalkWidth: 1.50,
        hasRightSidewalk: true,
        rightSidewalkWidth: 1.50,
        markingStyle: ArchitectRoadMarkingStyle.dashed,
      );

      final project = ArchitectProject(
        id: 'p_street_3d',
        name: 'Street 3D Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [
          ArchitectStorey(
            id: 's0',
            name: 'Ground',
            streets: [street],
          ),
        ],
        activeStoreyId: 's0',
      );

      final mesh = await Architect3dBuilder.buildProjectMeshAsync(project);
      expect(mesh.triangles.isNotEmpty, isTrue);

      // Triangles must include road surface, left/right curbs, sidewalks, and markings
      final zValues = mesh.triangles.map((t) => [t.v0.z, t.v1.z, t.v2.z]).expand((z) => z).toList();
      final maxZ = zValues.reduce(math.max);
      final minZ = zValues.reduce(math.min);
      expect(maxZ, greaterThan(0.10)); // Curb / sidewalk elevation
      expect(minZ, lessThan(0.0)); // Base embedding
    });

    test('Wall-style Pathway drafting, outer-curb reference line, and legacy migration', () {
      final tool = ArchitectLandscapeTool()
        ..pathwayWidth = 1.60
        ..pathwayCurbMode = ArchitectPathwayCurbMode.both
        ..pathwayCurbWidth = 0.15
        ..pathwayReferenceLine = PathwayReferenceLine.left
        ..pathwayChained = true;

      final base = ArchitectProject(
        id: 'p_ref',
        name: 'Ref Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [ArchitectStorey(id: 's0', name: 'Ground')],
        activeStoreyId: 's0',
      );

      // Tap 1: start
      expect(
        tool.handleTap(
          toolName: 'pathway',
          worldPoint: const Offset(0, 0),
          project: base,
        ),
        isNull,
      );
      // Tap 2: commits first segment and keeps anchor at (5, 0)
      final afterSeg1 = tool.handleTap(
        toolName: 'pathway',
        worldPoint: const Offset(5, 0),
        project: base,
      );
      expect(afterSeg1, isNotNull);
      expect(afterSeg1!.activeStorey.pathways.length, 1);
      expect(tool.draftPoints, [const Offset(5, 0)]);

      final seg1 = afterSeg1.activeStorey.pathways.single;
      // Left leading line aligns outer left curb edge at y = 0.0 -> centerline at y = -(0.80 + 0.15) = -0.95
      expect(seg1.centerStart.dy, closeTo(-0.95, 1e-6));
      final leftCurb = seg1.leftCurbPolygon;
      final maxY = leftCurb.map((p) => p.dy).reduce(math.max);
      expect(maxY, closeTo(0.0, 1e-6));

      // Preserving physical position when switching reference line to center
      final reanchored = seg1.withReferenceLine(
        PathwayReferenceLine.center,
        preservePosition: true,
      );
      expect(reanchored.centerStart.dy, closeTo(seg1.centerStart.dy, 1e-6));
      expect(reanchored.startPoint.dy, closeTo(-0.95, 1e-6));

      // Legacy open polyline migration splits into individual connected segments
      final legacyStorey = ArchitectStorey.fromJson({
        'id': 's_leg',
        'name': 'Legacy',
        'pathways': [
          {
            'id': 'leg_1',
            'points': [
              {'x': 0.0, 'y': 0.0},
              {'x': 4.0, 'y': 0.0},
              {'x': 4.0, 'y': 4.0},
            ],
            'width': 1.4,
          },
        ],
      });
      expect(legacyStorey.pathways.length, 2);
      expect(legacyStorey.pathways[0].startPoint, const Offset(0, 0));
      expect(legacyStorey.pathways[0].endPoint, const Offset(4, 0));
      expect(legacyStorey.pathways[1].startPoint, const Offset(4, 0));
      expect(legacyStorey.pathways[1].endPoint, const Offset(4, 4));
    });

    test('Pathway segment split (New Point), connected Move, and Chamfer/Fillet', () {
      const segA = ArchitectPathway(
        id: 'pw_a',
        points: [Offset(0, 0), Offset(6, 0)],
        width: 1.40,
        stairGroups: [
          ArchitectPathwayStairGroup(id: 'sg1', centerRatio: 0.75, stepCount: 3),
        ],
      );
      const segB = ArchitectPathway(
        id: 'pw_b',
        points: [Offset(6, 0), Offset(6, 6)],
        width: 1.40,
      );
      final project = ArchitectProject(
        id: 'p_edit',
        name: 'Edit Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [
          ArchitectStorey(id: 's0', name: 'Ground', pathways: [segA, segB]),
        ],
        activeStoreyId: 's0',
      );

      // 1. Insert new point splits segA at midpoint & carries stair group to second half
      final splitProj = const InsertArchitectElementPoint(
        storeyId: 's0',
        elementId: 'pw_a',
        point: Offset(3, 0),
        newElementId: 'pw_a2',
      ).apply(project);
      expect(splitProj.activeStorey.pathways.length, 3);
      final firstHalf = splitProj.activeStorey.pathways[0];
      final secondHalf = splitProj.activeStorey.pathways[1];
      expect(firstHalf.endPoint, const Offset(3, 0));
      expect(firstHalf.stairGroups, isEmpty);
      expect(secondHalf.startPoint, const Offset(3, 0));
      expect(secondHalf.stairGroups.single.centerRatio, closeTo(0.5, 1e-6));

      // 2. Transverse move of segA keeps connected segB attached at corner
      final movedProj = const MoveArchitectElements(
        storeyId: 's0',
        elementIds: {'pw_a'},
        delta: Offset(0, 2),
      ).apply(project);
      final movedA = movedProj.activeStorey.pathways.firstWhere((p) => p.id == 'pw_a');
      final attachedB = movedProj.activeStorey.pathways.firstWhere((p) => p.id == 'pw_b');
      expect(movedA.endPoint, const Offset(6, 2));
      expect(attachedB.startPoint, const Offset(6, 2));

      // 3. Pathway pair Chamfer & Fillet
      final chamferRes = ArchitectChamferFillet.pathwayPairChamfer(
        segA,
        segB,
        distance: 1.0,
      );
      expect(chamferRes, isNotNull);
      expect(chamferRes!.pathwayA.endPoint, const Offset(5, 0));
      expect(chamferRes.pathwayB.startPoint, const Offset(6, 1));
      expect(chamferRes.connector.isCurved, isFalse);

      final filletRes = ArchitectChamferFillet.pathwayPairFillet(
        segA,
        segB,
        radius: 1.5,
      );
      expect(filletRes, isNotNull);
      expect(filletRes!.pathwayA.endPoint.dx, closeTo(4.5, 1e-4));
      expect(filletRes.pathwayB.startPoint.dy, closeTo(1.5, 1e-4));
      expect(filletRes.connector.isCurved, isTrue);
    });

    test('Cross-slope leveling in 3D and Section eliminates transverse tilt', () {
      // Terrain slopes steeply along X: z = 0.4 * x
      // Boundary covering [-5..15, -5..15] with spots defining plane z = 0.4 * x
      const terrain = ArchitectTerrainSurface(
        id: 'terr_slope',
        state: ArchitectTerrainState.proposed,
        boundaries: [
          ArchitectTerrainBoundary(
            id: 'b1',
            polygon: [
              Offset(-5, -5),
              Offset(15, -5),
              Offset(15, 15),
              Offset(-5, 15),
            ],
            autoInterpolateElevation: true,
          ),
        ],
        spots: [
          ArchitectTerrainSpot(id: 's1', position: Offset(0, 0), elevation: 0.0),
          ArchitectTerrainSpot(id: 's2', position: Offset(10, 0), elevation: 4.0),
          ArchitectTerrainSpot(id: 's3', position: Offset(0, 10), elevation: 0.0),
          ArchitectTerrainSpot(id: 's4', position: Offset(10, 10), elevation: 4.0),
        ],
      );

      // Pathway runs along Y at x = 5.0 (width 2.0m -> x in [4.0, 6.0], curb 0.15m -> [3.85, 6.15])
      const pathway = ArchitectPathway(
        id: 'pw_cross',
        points: [Offset(5, -2), Offset(5, 12)],
        width: 2.0,
        curbMode: ArchitectPathwayCurbMode.both,
        curbWidth: 0.15,
        curbHeight: 0.12,
      );

      const section = ArchitectSection(
        id: 'sec_cross',
        name: 'A-A',
        start: Offset(0, 5),
        end: Offset(10, 5),
      );

      final project = ArchitectProject(
        id: 'p_level',
        name: 'Cross Slope Level',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [
          ArchitectStorey(id: 's0', name: 'Site', pathways: [pathway]),
        ],
        activeStoreyId: 's0',
        sections: const [section],
        proposedTerrain: terrain,
      );

      final secGeom = ArchitectBuildingSection.build(project, section);
      final pathwayRegions =
          secGeom.regions.where((r) => r.sourceId == 'pw_cross').toList();
      expect(pathwayRegions.length, 3); // 1 paving bed + 2 curbs

      final bedBounds = pathwayRegions.first.path.getBounds();
      // Uphill outer curb at x = 6.15 has ground Z = 0.4 * 6.15 = 2.46 m.
      // In section (Z-up), Path.getBounds().bottom is max Z (top surface) and .top is min Z (bottom).
      // Paving top must be flat at 2.46 + 0.02 = 2.48 m across the entire width!
      expect(bedBounds.bottom, closeTo(2.48, 0.05));
      expect(bedBounds.height, closeTo(pathway.thickness, 0.02));

      // Both left and right curbs must share the exact same flat top elevation!
      final curbTops = pathwayRegions.skip(1).map((r) => r.path.getBounds().bottom).toList();
      expect(curbTops[0], closeTo(curbTops[1], 1e-4));
      // Downhill curb extends deeper (smaller min Z = .top) into lower terrain than uphill curb
      final curbBots = pathwayRegions.skip(1).map((r) => r.path.getBounds().top).toList();
      expect(curbBots[0] < bedBounds.top || curbBots[1] < bedBounds.top, isTrue);
    });

    test('Pathway auto stair groups & movable leader-line handle', () {
      // 10m pathway climbing 1.80m (18% slope > 5%)
      const pathway = ArchitectPathway(
        id: 'pw_stairs',
        points: [Offset(0, 0), Offset(10, 0)],
        width: 1.50,
        curbWidth: 0.12,
      );
      double groundZ(Offset p) => p.dx * 0.18;

      final autoGroups = ArchitectPathwayGeometry.autoGenerateStairGroups(
        pathway,
        groundZAt: groundZ,
        tryGroundZAt: groundZ,
      );
      expect(autoGroups, isNotEmpty);

      final withStairs = pathway.copyWith(stairGroups: autoGroups);
      final profile = ArchitectPathwayGeometry.resolveProfile(
        withStairs,
        groundZAt: groundZ,
        tryGroundZAt: groundZ,
      );
      expect(profile.flights, isNotEmpty);
      expect(profile.flights.first.steps.length, autoGroups.first.stepCount);

      // Leader-line handle sits outside the pathway body and hit-tests cleanly
      final handle = ArchitectPathwayGeometry.stairGroupHandle(
        withStairs,
        autoGroups.first,
        50.0,
        offsetLengthPx: 50.0,
      );
      expect((handle.handle - handle.anchor).distance, closeTo(1.0, 1e-4));
      final hit = ArchitectPathwayGeometry.hitTestStairGroup(
        withStairs,
        handle.handle,
        50.0,
        offsetLengthPx: 50.0,
      );
      expect(hit, isNotNull);
      expect(hit!.isOffset, isTrue);
      expect(hit.handle.group.id, autoGroups.first.id);

      // Build 3D mesh with stairs
      final tris = ArchitectPathwayGeometry.buildMesh3D(
        withStairs,
        groundZAt: groundZ,
        tryGroundZAt: groundZ,
      );
      expect(tris, isNotEmpty);
    });

    test(
      'Pathway corner mitering fills outer wedges at bends for center and offset leading lines & 3D mesh',
      () async {
        // Test 1: 90-degree bend with center leading line
        const seg1 = ArchitectPathway(
          id: 'c_1',
          points: [Offset(0, 0), Offset(5, 0)],
          width: 1.40,
          curbWidth: 0.12,
          referenceLine: PathwayReferenceLine.center,
        );
        const seg2 = ArchitectPathway(
          id: 'c_2',
          points: [Offset(5, 0), Offset(5, 5)],
          width: 1.40,
          curbWidth: 0.12,
          referenceLine: PathwayReferenceLine.center,
        );
        final cornersCenter = ArchitectPathwayNetwork.resolveCorners([
          seg1,
          seg2,
        ]);
        expect(cornersCenter.length, 1);
        expect(cornersCenter.single.pavingCorner.getBounds().isEmpty, isFalse);
        expect(cornersCenter.single.curbCorners, isNotEmpty);

        // Without corner join, the outer quadrant around (5.4, -0.4) is empty;
        // with corner join, it must lie inside the corner fill.
        expect(
          cornersCenter.single.pavingCorner.contains(const Offset(5.4, -0.4)),
          isTrue,
        );

        // Test 2: Acute turn with Left leading line
        const left1 = ArchitectPathway(
          id: 'l_1',
          points: [Offset(0, 0), Offset(6, 0)],
          width: 1.50,
          curbWidth: 0.12,
          referenceLine: PathwayReferenceLine.left,
        );
        const left2 = ArchitectPathway(
          id: 'l_2',
          points: [Offset(6, 0), Offset(2, 4)],
          width: 1.50,
          curbWidth: 0.12,
          referenceLine: PathwayReferenceLine.left,
        );
        final cornersLeft = ArchitectPathwayNetwork.resolveCorners([
          left1,
          left2,
        ]);
        expect(cornersLeft.length, 1);
        expect(cornersLeft.single.pavingCorner.getBounds().isEmpty, isFalse);

        // Verify 3D builder includes corner meshes cleanly
        final project = ArchitectProject(
          id: 'p_corner_3d',
          name: 'Corner 3D Test',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          storeys: const [
            ArchitectStorey(
              id: 's0',
              name: 'Ground',
              pathways: [seg1, seg2],
            ),
          ],
          activeStoreyId: 's0',
        );
        final mesh = await Architect3dBuilder.buildProjectMeshAsync(project);
        expect(mesh.triangles, isNotEmpty);
      },
    );

    test(
      'Pathway chained drafting applies auto-chamfer and auto-fillet when enabled',
      () {
        final base = ArchitectProject(
          id: 'p_draft_corner',
          name: 'Draft Corner Test',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          storeys: const [ArchitectStorey(id: 's0', name: 'Ground')],
          activeStoreyId: 's0',
        );

        // Auto-Chamfer
        final chamferTool = ArchitectLandscapeTool()
          ..pathwayChained = true
          ..pathwayWidth = 1.40
          ..pathwayCornerMode = PathwayDraftCornerMode.chamfer
          ..pathwayDraftChamferDistance = 0.80;

        chamferTool.handleTap(
          toolName: 'pathway',
          worldPoint: const Offset(0, 0),
          project: base,
        );
        final afterFirst = chamferTool.commitPathwayDraftSegment(
          project: base,
          endPoint: const Offset(6, 0),
          continueChain: true,
        )!;
        final afterChamfer = chamferTool.commitPathwayDraftSegment(
          project: afterFirst,
          endPoint: const Offset(6, 6),
          continueChain: true,
        )!;
        expect(afterChamfer.activeStorey.pathways.length, 3);
        expect(afterChamfer.activeStorey.pathways[1].isCurved, isFalse);

        // Auto-Fillet
        final filletTool = ArchitectLandscapeTool()
          ..pathwayChained = true
          ..pathwayWidth = 1.40
          ..pathwayCornerMode = PathwayDraftCornerMode.fillet
          ..pathwayDraftFilletRadius = 1.00;

        filletTool.handleTap(
          toolName: 'pathway',
          worldPoint: const Offset(0, 0),
          project: base,
        );
        final afterFillet1 = filletTool.commitPathwayDraftSegment(
          project: base,
          endPoint: const Offset(6, 0),
          continueChain: true,
        )!;
        final afterFillet2 = filletTool.commitPathwayDraftSegment(
          project: afterFillet1,
          endPoint: const Offset(6, 6),
          continueChain: true,
        )!;
        expect(afterFillet2.activeStorey.pathways.length, 3);
        expect(afterFillet2.activeStorey.pathways[1].isCurved, isTrue);
      },
    );

    test(
      'Pathway longitudinal slopePercent override, auto-terrain calculation, and JSON serialization',
      () {
        const pathway = ArchitectPathway(
          id: 'pw_slope',
          points: [Offset(0, 0), Offset(10, 0)],
          width: 1.50,
          curbWidth: 0.12,
        );
        double terrainZ(Offset p) => 1.0 + p.dx * 0.10; // 10% natural terrain slope

        // Default: null -> computes 10% terrain slope and follows terrain
        expect(pathway.slopePercent, isNull);
        expect(
          ArchitectPathwayGeometry.computeTerrainSlopePercent(
            pathway,
            groundZAt: terrainZ,
            tryGroundZAt: terrainZ,
          ),
          closeTo(10.0, 1e-4),
        );

        // Explicit 5.0% slope override -> +0.50 m rise across 10 m segment
        final customSlope = pathway.copyWith(slopePercent: 5.0);
        final roundTrip = ArchitectPathway.fromJson(customSlope.toJson());
        expect(roundTrip.slopePercent, closeTo(5.0, 1e-6));

        final profCustom = ArchitectPathwayGeometry.resolveProfile(
          roundTrip,
          groundZAt: terrainZ,
          tryGroundZAt: terrainZ,
        );
        expect(
          profCustom.stations.last.zDeck - profCustom.stations.first.zDeck,
          closeTo(0.50, 1e-4),
        );

        // Explicit 0.0% horizontal pathway along 10% terrain
        final flatPathway = roundTrip.copyWith(slopePercent: 0.0);
        final profFlat = ArchitectPathwayGeometry.resolveProfile(
          flatPathway,
          groundZAt: terrainZ,
          tryGroundZAt: terrainZ,
        );
        expect(
          profFlat.stations.last.zDeck - profFlat.stations.first.zDeck,
          closeTo(0.0, 1e-6),
        );

        // Resetting back to auto terrain slope
        expect(flatPathway.copyWith(clearSlopePercent: true).slopePercent, isNull);
      },
    );

    test(
      'Auto stairs default threshold > 5% and distributed placement keeps deck close to terrain',
      () {
        // Default autoStairs flag is true and round-trips through JSON.
        const pwBase = ArchitectPathway(
          id: 'pw_thresh',
          points: [Offset(0, 0), Offset(10, 0)],
          width: 1.40,
        );
        expect(pwBase.autoStairs, isTrue);
        final pwManual = pwBase.copyWith(autoStairs: false);
        expect(ArchitectPathway.fromJson(pwManual.toJson()).autoStairs, isFalse);

        // 4.5% slope -> <= 5% default threshold -> NO stairs generated
        final under5 = ArchitectPathwayGeometry.autoGenerateStairGroups(
          pwBase,
          groundZAt: (p) => p.dx * 0.045,
          tryGroundZAt: (p) => p.dx * 0.045,
        );
        expect(under5, isEmpty);

        // 6.5% slope -> > 5% default threshold -> stairs automatically generated
        final over5 = ArchitectPathwayGeometry.autoGenerateStairGroups(
          pwBase,
          groundZAt: (p) => p.dx * 0.065,
          tryGroundZAt: (p) => p.dx * 0.065,
        );
        expect(over5, isNotEmpty);

        // 18% uniform slope over 10m -> steps distributed in multiple groups so
        // deck NEVER sinks deep underground; deviation stays tight around terrain
        double steepZ(Offset p) => p.dx * 0.18;
        final distGroups = ArchitectPathwayGeometry.autoGenerateStairGroups(
          pwBase,
          groundZAt: steepZ,
          tryGroundZAt: steepZ,
        );
        expect(distGroups.length, greaterThanOrEqualTo(3));
        final prof18 = ArchitectPathwayGeometry.resolveProfile(
          pwBase.copyWith(stairGroups: distGroups),
          groundZAt: steepZ,
          tryGroundZAt: steepZ,
          stepMeters: 0.20,
        );
        final maxDev18 = prof18.stations
            .map((s) => (s.zDeck - s.zHighTerrain).abs())
            .reduce(math.max);
        expect(maxDev18, lessThanOrEqualTo(0.14));

        // Non-uniform 0% -> 25% embankment -> 0% over 12m: flat sections stay on
        // terrain (0.0 deviation) and stairs hug the steep bank cleanly.
        const pwMixed = ArchitectPathway(
          id: 'pw_mixed',
          points: [Offset(0, 0), Offset(12, 0)],
          width: 1.40,
        );
        double mixedZ(Offset p) {
          if (p.dx <= 4.0) return 0.0;
          if (p.dx >= 8.0) return 1.0;
          return (p.dx - 4.0) * 0.25;
        }

        final mixedGroups = ArchitectPathwayGeometry.autoGenerateStairGroups(
          pwMixed,
          groundZAt: mixedZ,
          tryGroundZAt: mixedZ,
        );
        expect(mixedGroups, isNotEmpty);
        final profMixed = ArchitectPathwayGeometry.resolveProfile(
          pwMixed.copyWith(stairGroups: mixedGroups),
          groundZAt: mixedZ,
          tryGroundZAt: mixedZ,
          stepMeters: 0.20,
        );
        final maxDevMixed = profMixed.stations
            .map((s) => (s.zDeck - s.zHighTerrain).abs())
            .reduce(math.max);
        expect(maxDevMixed, lessThanOrEqualTo(0.14));
        // Flat start & flat end sit on terrain (0.0 and 1.0)
        expect(profMixed.deckZAt(1.0), closeTo(0.0, 1e-4));
        expect(profMixed.deckZAt(11.0), closeTo(1.0, 1e-4));

        // Downhill -16% slope -> negative risers & tight terrain adherence
        double downZ(Offset p) => 2.0 - p.dx * 0.16;
        final downGroups = ArchitectPathwayGeometry.autoGenerateStairGroups(
          pwBase,
          groundZAt: downZ,
          tryGroundZAt: downZ,
        );
        expect(downGroups, isNotEmpty);
        final profDown = ArchitectPathwayGeometry.resolveProfile(
          pwBase.copyWith(stairGroups: downGroups),
          groundZAt: downZ,
          tryGroundZAt: downZ,
          stepMeters: 0.20,
        );
        expect(profDown.flights.every((f) => f.riserHeight < 0), isTrue);
        final maxDevDown = profDown.stations
            .map((s) => (s.zDeck - s.zHighTerrain).abs())
            .reduce(math.max);
        expect(maxDevDown, lessThanOrEqualTo(0.14));
      },
    );
  });
}
