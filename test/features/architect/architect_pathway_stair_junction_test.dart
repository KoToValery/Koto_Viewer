import 'dart:math' as math;
import 'dart:ui' show Color, Path;

import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_builder.dart';
import 'package:kotoview/src/features/architect/rendering/architect_path_solid.dart';
import 'package:kotoview/src/features/architect/services/architect_pathway_geometry.dart';
import 'package:kotoview/src/features/dxf_3d_viewer/models/mesh_3d.dart';

const _pathway = ArchitectPathway(
  id: 'stairs',
  points: [Offset.zero, Offset(6, 0)],
  width: 1.6,
  stairGroups: [
    ArchitectPathwayStairGroup(id: 'flight', centerRatio: .1, stepCount: 2),
  ],
);

List<Vector3> _points(Triangle3D triangle) => [
  triangle.v0,
  triangle.v1,
  triangle.v2,
];

void main() {
  test('a bend keeps the stair outside the paving and curb junction', () {
    const approach = ArchitectPathway(
      id: 'approach',
      points: [Offset(0, -4), Offset.zero],
      width: 1.8,
      curbWidth: .12,
    );
    for (final reference in [
      PathwayReferenceLine.center,
      PathwayReferenceLine.left,
    ]) {
      final path = _pathway.copyWith(referenceLine: reference);
      final previous = approach.copyWith(referenceLine: reference);
      final corners = ArchitectPathwayNetwork.resolveCorners([previous, path]);
      expect(corners, hasLength(1));
      final resolved = ArchitectPathwayNetwork.withStairLandings(path, corners);
      final group = resolved.stairGroups.single;
      final start =
          group.centerRatio * path.centerlineLength - group.runLength / 2;
      final threshold = corners.single.pavingCorner.getBounds().right;
      expect(start, greaterThanOrEqualTo(threshold - 1e-6));
      expect(group.stepCount, 2);
      expect(path.stairGroups.single.centerRatio, .1);
    }

    final reversed = _pathway.copyWith(
      points: _pathway.points.reversed.toList(),
      stairGroups: [_pathway.stairGroups.single.copyWith(centerRatio: .9)],
    );
    final corners = ArchitectPathwayNetwork.resolveCorners([
      approach,
      reversed,
    ]);
    final group = ArchitectPathwayNetwork.withStairLandings(
      reversed,
      corners,
    ).stairGroups.single;
    final lastRiser =
        group.centerRatio * reversed.centerlineLength + group.runLength / 2;
    expect(
      lastRiser,
      lessThanOrEqualTo(6 - corners.single.pavingCorner.getBounds().right),
    );
    expect(group.stepCount, 2);
  });

  test(
    'a short run between bends fits whole treads and preserves saved groups',
    () {
      final path = _pathway.copyWith(
        points: [Offset.zero, const Offset(2.45, 0)],
      );
      const approach = ArchitectPathway(
        id: 'approach',
        points: [Offset(0, -4), Offset.zero],
        width: 1.8,
        curbWidth: .12,
      );
      final exit = approach.copyWith(
        id: 'exit',
        points: [path.endPoint, path.endPoint + const Offset(0, 4)],
      );
      final corners = ArchitectPathwayNetwork.resolveCorners([
        approach,
        path,
        exit,
      ]);
      final fitted = ArchitectPathwayNetwork.withStairLandings(path, corners);
      final tread = fitted.stairGroups.single;
      expect(tread.stepCount, 1);
      expect(tread.treadDepth, path.stairGroups.single.treadDepth);
      expect(path.stairGroups.single.stepCount, 2);
      final station = tread.centerRatio * path.centerlineLength;
      final left = station - tread.runLength / 2;
      final right = station + tread.runLength / 2;
      for (final corner in corners) {
        final paving = corner.pavingCorner.getBounds();
        expect(left >= paving.right || right <= paving.left, isTrue);
      }
    },
  );

  test(
    'first uphill riser and both curbs step vertically in mesh and section',
    () {
      for (final sign in [1, -1]) {
        double ground(Offset p) => p.dx * .20 * sign;
        final profile = ArchitectPathwayGeometry.resolveProfile(
          _pathway,
          groundZAt: ground,
          tryGroundZAt: ground,
        );
        final flight = profile.flights.single;
        final s = sign > 0 ? flight.sStart : flight.sEnd;
        final low = sign > 0 ? flight.zStart : flight.zEnd;
        final high = sign > 0
            ? flight.steps.first.zTop
            : flight.steps.last.zTop;
        expect(high, greaterThan(low));
        final mesh = ArchitectPathwayGeometry.buildMesh3D(
          _pathway,
          groundZAt: ground,
          tryGroundZAt: ground,
        );
        final riser = mesh.where(
          (t) =>
              t.color == const Color(0xFF8C867E) &&
              _points(t).every((p) => (p.x - s).abs() < 1e-7),
        );
        expect(riser, hasLength(2));
        final vertices = riser.expand(_points).toList();
        expect(vertices.map((p) => p.y), containsAll([-.8, .8]));
        for (final v in vertices) {
          expect(
            v.z,
            anyOf(closeTo(low + .02, 1e-8), closeTo(high + .02, 1e-8)),
          );
        }
        final curbRisers = mesh.where(
          (t) =>
              t.color == const Color(0xFFA8A29E) &&
              _points(t).every((p) => (p.x - s).abs() < 1e-7),
        );
        expect(curbRisers, hasLength(4));

        final section = ArchitectPathwayGeometry.buildSectionPaths(
          _pathway,
          const ArchitectSection(
            id: 'cut',
            start: Offset.zero,
            end: Offset(6, 0),
          ),
          groundZAt: ground,
          tryGroundZAt: ground,
          cutIntervals: (_, _) => const [(0, 6)],
        ).pavingBeds.single;
        final z = high + _pathway.elevationOffset - .02;
        expect(section.contains(Offset(s + sign * .00001, z)), isTrue);
        expect(section.contains(Offset(s - sign * .00001, z)), isFalse);
      }
    },
  );

  test('site terrain is cut out beneath the stair paving', () {
    const surface = ArchitectTerrainSurface(
      contours: [
        ArchitectTerrainContour(
          id: 'low',
          points: [Offset(-2, -3), Offset(-2, 3)],
          elevation: 0,
        ),
        ArchitectTerrainContour(
          id: 'high',
          points: [Offset(8, -3), Offset(8, 3)],
          elevation: 2,
        ),
      ],
    );
    final project = ArchitectProject(
      id: 'stairs-site',
      name: '',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      storeys: const [
        ArchitectStorey(id: 'site', name: '', pathways: [_pathway]),
      ],
      activeStoreyId: 'site',
      proposedTerrain: surface,
    );
    final sources = <Triangle3D, String>{};
    Architect3dBuilder.buildProjectMesh(project, sources: sources);
    final terrain = sources.entries.where(
      (e) => e.value == 'terrain_proposed' && e.key.normal.z > .1,
    );
    expect(terrain, isNotEmpty);
    final paving = Path()..addPolygon(_pathway.pavingPolygon, true);
    for (final entry in terrain) {
      final c = entry.key.centroid;
      expect(paving.contains(Offset(c.x, c.y)), isFalse);
    }
  });

  test(
    'coupled stair solver yields proportional risers on dipping lead-ins and variable grades',
    () {
      // Dipping lead-in followed by 10% climb with saved 2-step flights.
      const leadInPath = ArchitectPathway(
        id: 'lead_in',
        points: [Offset.zero, Offset(15.5, 0)],
        width: 1.5,
        curbWidth: 0.15,
        curbHeight: 0.12,
        stairGroups: [
          ArchitectPathwayStairGroup(
            id: 's0',
            centerRatio: 0.21,
            stepCount: 2,
          ),
          ArchitectPathwayStairGroup(
            id: 's1',
            centerRatio: 0.45,
            stepCount: 2,
          ),
          ArchitectPathwayStairGroup(
            id: 's2',
            centerRatio: 0.68,
            stepCount: 2,
          ),
          ArchitectPathwayStairGroup(
            id: 's3',
            centerRatio: 0.90,
            stepCount: 2,
          ),
        ],
      );
      double dipGround(Offset p) =>
          p.dx < 2.0 ? -0.03 * p.dx : -0.06 + (p.dx - 2.0) * 0.10;
      final dipProfile = ArchitectPathwayGeometry.resolveProfile(
        leadInPath,
        groundZAt: dipGround,
        tryGroundZAt: dipGround,
      );
      final dipRisers = [for (final f in dipProfile.flights) f.riserHeight];
      expect(dipRisers, hasLength(4));
      final minDip = dipRisers.reduce(math.min);
      final maxDip = dipRisers.reduce(math.max);
      expect(minDip, greaterThanOrEqualTo(0.12));
      expect(maxDip / minDip, lessThanOrEqualTo(1.05));

      // Variable 7% -> 15% hillside: auto stairs maintain comfortable uniform risers.
      const varPath = ArchitectPathway(
        id: 'var_slope',
        points: [Offset.zero, Offset(14.0, 0)],
        width: 1.5,
      );
      double varGround(Offset p) =>
          p.dx <= 7.0 ? p.dx * 0.07 : 0.49 + (p.dx - 7.0) * 0.15;
      final autoGroups = ArchitectPathwayGeometry.autoGenerateStairGroups(
        varPath,
        groundZAt: varGround,
        tryGroundZAt: varGround,
      );
      expect(autoGroups, isNotEmpty);
      final varProfile = ArchitectPathwayGeometry.resolveProfile(
        varPath.copyWith(stairGroups: autoGroups),
        groundZAt: varGround,
        tryGroundZAt: varGround,
        stepMeters: 0.20,
      );
      for (final f in varProfile.flights) {
        expect(f.riserHeight, inInclusiveRange(0.12, 0.18));
      }
      final varMaxDev = varProfile.stations
          .map((s) => (s.zDeck - s.zHighTerrain).abs())
          .reduce(math.max);
      expect(varMaxDev, lessThanOrEqualTo(0.18));

      // Manual flight on moderate 4% slope keeps proportional risers, never < 3 cm.
      const gentlePath = ArchitectPathway(
        id: 'gentle_manual',
        points: [Offset.zero, Offset(10.0, 0)],
        width: 1.5,
        stairGroups: [
          ArchitectPathwayStairGroup(
            id: 'g0',
            centerRatio: 0.5,
            stepCount: 2,
          ),
        ],
      );
      double gentleGround(Offset p) => p.dx * 0.04;
      final gentleProfile = ArchitectPathwayGeometry.resolveProfile(
        gentlePath,
        groundZAt: gentleGround,
        tryGroundZAt: gentleGround,
      );
      expect(
        gentleProfile.flights.single.riserHeight,
        greaterThanOrEqualTo(0.11),
      );
    },
  );

  test(
    'mitered corners stay spike-free across acute, right, and obtuse bends',
    () {
      for (final interior in [45.0, 90.0, 101.0, 135.0, 150.0, 170.0]) {
        final rad = interior * math.pi / 180.0;
        final dirB = Offset(math.sin(rad), -math.cos(rad));
        const segA = ArchitectPathway(
          id: 'segA',
          points: [Offset(0, -6), Offset.zero],
          width: 1.5,
          curbWidth: 0.15,
          curbHeight: 0.12,
        );
        final segB = ArchitectPathway(
          id: 'segB',
          points: [Offset.zero, dirB * 6.0],
          width: 1.5,
          curbWidth: 0.15,
          curbHeight: 0.12,
          stairGroups: const [
            ArchitectPathwayStairGroup(
              id: 'b_stairs',
              centerRatio: 0.05,
              stepCount: 2,
            ),
          ],
        );
        final corners = ArchitectPathwayNetwork.resolveCorners([segA, segB]);
        expect(corners, hasLength(1), reason: 'interior=$interior');
        final corner = corners.single;
        expect(corner.curbCorners, hasLength(1), reason: 'interior=$interior');

        final curbBounds = corner.curbCorners.single.path.getBounds();
        final maxCurbDist = [
          curbBounds.topLeft,
          curbBounds.topRight,
          curbBounds.bottomLeft,
          curbBounds.bottomRight,
        ].map((p) => p.distance).reduce(math.max);
        expect(maxCurbDist, lessThan(3.6), reason: 'interior=$interior');

        if (interior >= 150.0) {
          final pavBounds = corner.pavingCorner.getBounds();
          final maxAlong = [
            for (final contour in ArchitectPathSolid.contours(
              corner.pavingCorner,
              preserveShortEdges: true,
            ))
              for (final pt in contour)
                math.max(
                  (-pt.dy),
                  pt.dx * dirB.dx + pt.dy * dirB.dy,
                ),
          ].reduce(math.max);
          expect(pavBounds.isEmpty, isFalse);
          expect(maxAlong, lessThan(0.35), reason: 'interior=$interior');
        }

        final landed = ArchitectPathwayNetwork.withStairLandings(segB, corners);
        final bounds = ArchitectPathwayNetwork.landingBounds(segB, corners);
        final group = landed.stairGroups.single;
        final flightStart =
            group.centerRatio * segB.centerlineLength - group.runLength * 0.5;
        expect(flightStart, greaterThanOrEqualTo(bounds.start - 1e-6));
      }
    },
  );

  test(
    '3D pathway network clips inner curbs, unifies bend heights, and cuts corner terrain',
    () {
      const segA = ArchitectPathway(
        id: 'bend_a',
        points: [Offset(0, 6), Offset(0, 0)],
        width: 1.5,
        curbWidth: 0.15,
        curbHeight: 0.12,
        elevationOffset: 0.02,
        stairGroups: [
          ArchitectPathwayStairGroup(
            id: 'st_a',
            centerRatio: 0.5,
            stepCount: 2,
          ),
        ],
      );
      final dirB = Offset(
        math.sin(101.0 * math.pi / 180.0),
        -math.cos(101.0 * math.pi / 180.0),
      );
      final segB = ArchitectPathway(
        id: 'bend_b',
        points: [Offset.zero, dirB * 6.0],
        width: 1.5,
        curbWidth: 0.15,
        curbHeight: 0.12,
        elevationOffset: 0.02,
        stairGroups: const [
          ArchitectPathwayStairGroup(
            id: 'st_b',
            centerRatio: 0.5,
            stepCount: 2,
          ),
        ],
      );
      double slopedGround(Offset p) => 0.12 * p.dx + 0.08 * p.dy;

      final meshes = ArchitectPathwayGeometry.buildNetworkMeshes3D(
        [segA, segB],
        groundZAt: slopedGround,
        tryGroundZAt: slopedGround,
      );
      final allTris = [for (final m in meshes) ...m.tris];
      expect(allTris, isNotEmpty);

      // 1. Zero curb triangles inside either segment's inset paving polygon.
      final insetA = Path()
        ..addPolygon([
          Offset(-0.71, 6.0),
          Offset(0.71, 6.0),
          Offset(0.71, 0.04),
          Offset(-0.71, 0.04),
        ], true);
      final nB = Offset(-dirB.dy, dirB.dx);
      final insetB = Path()
        ..addPolygon([
          dirB * 0.04 + nB * 0.71,
          dirB * 6.0 + nB * 0.71,
          dirB * 6.0 - nB * 0.71,
          dirB * 0.04 - nB * 0.71,
        ], true);
      final curbTris = allTris.where(
        (t) =>
            t.color == const Color(0xFFD6D3D1) ||
            t.color == const Color(0xFFA8A29E),
      );
      expect(curbTris, isNotEmpty);
      for (final t in curbTris) {
        final c = Offset(t.centroid.x, t.centroid.y);
        expect(insetA.contains(c), isFalse);
        expect(insetB.contains(c), isFalse);
      }

      // 2. Outer corner wedge and both segment ends share the exact same top Z.
      final pavTopsNearNode = allTris
          .where(
            (t) =>
                t.color == const Color(0xFFB8C0C8) &&
                t.normal.z.abs() > 0.9 &&
                Offset(t.centroid.x, t.centroid.y).distance < 0.95,
          )
          .map((t) => t.centroid.z)
          .toList();
      expect(pavTopsNearNode, isNotEmpty);
      expect(
        pavTopsNearNode.reduce(math.max) - pavTopsNearNode.reduce(math.min),
        lessThan(1e-6),
      );

      // 3. Outer corner curb triangles exist at matching curb height (+0.10m above paving).
      final cornerCurbTops = allTris
          .where(
            (t) =>
                t.color == const Color(0xFFD6D3D1) &&
                t.normal.z.abs() > 0.9 &&
                t.centroid.x < -0.75 &&
                t.centroid.y < 0.0,
          )
          .map((t) => t.centroid.z)
          .toList();
      expect(cornerCurbTops, isNotEmpty);
      expect(
        cornerCurbTops.first,
        closeTo(pavTopsNearNode.first + (0.12 - 0.02), 1e-6),
      );

      // 4. Terrain triangles are cut out beneath the connected stepped corner wedge.
      const surface = ArchitectTerrainSurface(
        contours: [
          ArchitectTerrainContour(
            id: 'low',
            points: [Offset(-4, -8), Offset(-4, 8)],
            elevation: 0,
          ),
          ArchitectTerrainContour(
            id: 'high',
            points: [Offset(8, -8), Offset(8, 8)],
            elevation: 2,
          ),
        ],
      );
      final project = ArchitectProject(
        id: 'bend-site',
        name: '',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: [
          ArchitectStorey(id: 'site', name: '', pathways: [segA, segB]),
        ],
        activeStoreyId: 'site',
        proposedTerrain: surface,
      );
      final sources = <Triangle3D, String>{};
      Architect3dBuilder.buildProjectMesh(project, sources: sources);
      final terrainTop = sources.entries.where(
        (e) => e.value == 'terrain_proposed' && e.key.normal.z > 0.1,
      );
      final cornerPaving =
          ArchitectPathwayNetwork.resolveCorners([segA, segB]).single.pavingCorner;
      for (final entry in terrainTop) {
        final c = Offset(entry.key.centroid.x, entry.key.centroid.y);
        expect(cornerPaving.contains(c), isFalse);
      }
    },
  );
}
