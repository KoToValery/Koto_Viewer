import 'dart:ui' show Color, Path;

import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_builder.dart';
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
}
