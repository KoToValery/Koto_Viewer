import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_annotations.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_landscape_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_selection_candidates.dart';
import 'package:kotoview/src/features/cad_3d/models/mesh_3d.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_camera.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_picking.dart';

void main() {
  group('Package 1 — Terrain Object Lifecycle, Datum & Spline Contours', () {
    test(
      'boundaryRect creates outer boundary with autoInterpolateElevation that does not pull contours to 0.00',
      () {
        final tool = ArchitectLandscapeTool()
          ..terrainState = ArchitectTerrainState.existing
          ..terrainMode = ArchitectTerrainDraftMode.boundaryRect
          ..terrainDatumElevation = 540.0;

        var project = ArchitectProject.starterWithCatalog(
          name: 'Terrain Test',
          storeyCount: 1,
        );
        project = project.copyWith(activeStoreyId: project.siteStorey!.id);

        expect(
          tool.handleTap(
            toolName: 'terrain',
            worldPoint: const Offset(0, 0),
            project: project,
          ),
          isNull,
        );
        final afterRect = tool.handleTap(
          toolName: 'terrain',
          worldPoint: const Offset(20, 20),
          project: project,
        );
        expect(afterRect, isNotNull);
        expect(afterRect!.existingTerrain.hasOuterBoundary, isTrue);
        expect(
          afterRect.existingTerrain.boundaries.single.autoInterpolateElevation,
          isTrue,
        );

        // Add two contours at +1.00 and +3.00 relative (541.00 and 543.00 abs).
        final withContours = afterRect.copyWith(
          existingTerrain: afterRect.existingTerrain.copyWith(
            contours: const [
              ArchitectTerrainContour(
                id: 'c1',
                points: [Offset(0, 5), Offset(20, 5)],
                elevation: 1.0,
                rawAbsoluteElevation: 541.0,
              ),
              ArchitectTerrainContour(
                id: 'c2',
                points: [Offset(0, 15), Offset(20, 15)],
                elevation: 3.0,
                rawAbsoluteElevation: 543.0,
              ),
            ],
          ),
        );

        // Midpoint at (10, 10) must be ~2.00, NOT pulled toward 0.00 by outer boundary!
        final zMid = withContours.existingTerrain.evaluateElevationAt(
          const Offset(10, 10),
        );
        expect(zMid, isNotNull);
        expect(zMid!, closeTo(2.0, 0.25));
      },
    );

    test(
      'updateSurfaceDatum recalculates relative elevations from rawAbsoluteElevation',
      () {
        final project = ArchitectProject.starterWithCatalog(
          name: 'Datum Test',
          storeyCount: 1,
        ).copyWith(
          existingTerrain: const ArchitectTerrainSurface(
            state: ArchitectTerrainState.existing,
            datumElevation: 540.0,
            contours: [
              ArchitectTerrainContour(
                id: 'c1',
                points: [Offset(0, 0), Offset(10, 0)],
                elevation: 2.5,
                rawAbsoluteElevation: 542.5,
              ),
            ],
            spots: [
              ArchitectTerrainSpot(
                id: 's1',
                position: Offset(5, 5),
                elevation: -1.0,
                rawAbsoluteElevation: 539.0,
              ),
            ],
          ),
        );

        final updated = ArchitectLandscapeTool.updateSurfaceDatum(
          project,
          state: ArchitectTerrainState.existing,
          newDatum: 542.0,
        );

        expect(updated.existingTerrain.datumElevation, closeTo(542.0, 1e-6));
        expect(
          updated.existingTerrain.contours.single.elevation,
          closeTo(0.5, 1e-4),
        );
        expect(
          updated.existingTerrain.contours.single.rawAbsoluteElevation,
          closeTo(542.5, 1e-4),
        );
        expect(
          updated.existingTerrain.spots.single.elevation,
          closeTo(-3.0, 1e-4),
        );
      },
    );

    test(
      'cloneExistingToProposed copies boundaries, contours and spots with independent IDs',
      () {
        final project = ArchitectProject.starterWithCatalog(
          name: 'Clone Test',
          storeyCount: 1,
        ).copyWith(
          existingTerrain: const ArchitectTerrainSurface(
            state: ArchitectTerrainState.existing,
            datumElevation: 100.0,
            boundaries: [
              ArchitectTerrainBoundary(
                id: 'b1',
                polygon: [Offset(0, 0), Offset(10, 0), Offset(10, 10), Offset(0, 10)],
                autoInterpolateElevation: true,
              ),
            ],
            contours: [
              ArchitectTerrainContour(
                id: 'c1',
                points: [Offset(1, 2), Offset(5, 4), Offset(9, 2)],
                elevation: 1.5,
                rawAbsoluteElevation: 101.5,
                isSpline: true,
              ),
            ],
          ),
        );

        final cloned = ArchitectLandscapeTool.cloneExistingToProposed(project);
        expect(cloned.proposedTerrain.state, ArchitectTerrainState.proposed);
        expect(cloned.proposedTerrain.datumElevation, 100.0);
        expect(cloned.proposedTerrain.boundaries.length, 1);
        expect(cloned.proposedTerrain.boundaries.single.id, isNot('b1'));
        expect(cloned.proposedTerrain.contours.single.id, isNot('c1'));
        expect(cloned.proposedTerrain.contours.single.isSpline, isTrue);
        // Spline contour resolvedPolyline produces smooth interpolated points passing through input vertices.
        final sampled = cloned.proposedTerrain.contours.single.resolvedPolyline();
        expect(sampled.length, greaterThan(3));
      },
    );

    test(
      'moving a flat pad independently adopts the target terrain or clears its old host',
      () {
        const host = ArchitectTerrainBoundary(
          id: 'existing',
          polygon: [Offset.zero, Offset(10, 0), Offset(10, 10), Offset(0, 10)],
        );
        const pad = ArchitectTerrainBoundary(
          id: 'pad',
          polygon: [Offset(1, 1), Offset(5, 1), Offset(5, 5), Offset(1, 5)],
          isFlatPad: true,
          hostBoundaryId: 'existing',
        );
        final project =
            ArchitectProject.starterWithCatalog(
              name: 'Pad host',
              storeyCount: 1,
            ).copyWith(
              existingTerrain: const ArchitectTerrainSurface(
                boundaries: [host, pad],
              ),
            );
        final targetHost = host.copyWith(id: 'proposed');
        final withTarget = project.copyWith(
          proposedTerrain: project.proposedTerrain.copyWith(
            boundaries: [targetHost],
          ),
        );

        ArchitectTerrainBoundary movePad(ArchitectProject source) {
          final moved = ArchitectLandscapeTool.changeTerrainState(
            source,
            pad.id,
            ArchitectTerrainState.proposed,
          )!.project;
          expect(moved.existingTerrain.boundaries, [host]);
          return moved.proposedTerrain.boundaries.last;
        }

        final moved = movePad(withTarget);
        expect(moved.hostBoundaryId, targetHost.id);
        expect(
          ArchitectTerrainBoundary.fromJson(moved.toJson()).hostBoundaryId,
          targetHost.id,
        );
        expect(movePad(project).hostBoundaryId, isNull);
      },
    );

    test(
      'contour tool handleTap appends draft points and commits spline contour',
      () {
        final tool = ArchitectLandscapeTool()
          ..terrainState = ArchitectTerrainState.existing
          ..contourAutoTrace = false
          ..terrainDatumElevation = 500.0
          ..contourAbsoluteElevation = 502.5;

        var project = ArchitectProject.starterWithCatalog(
          name: 'Contour Tool Tap Test',
          storeyCount: 1,
        );
        project = project.copyWith(activeStoreyId: project.siteStorey!.id);

        expect(
          tool.handleTap(
            toolName: 'contour',
            worldPoint: const Offset(0, 2),
            project: project,
          ),
          isNull,
        );
        expect(
          tool.handleTap(
            toolName: 'contour',
            worldPoint: const Offset(5, 4),
            project: project,
          ),
          isNull,
        );
        expect(tool.draftPoints, hasLength(2));
        expect(tool.canCommit('contour'), isTrue);

        final committed = tool.commitDraft(
          toolName: 'contour',
          project: project,
        );
        expect(committed, isNotNull);
        final contour = committed!.existingTerrain.contours.single;
        expect(contour.isSpline, isTrue);
        expect(contour.elevation, closeTo(2.5, 1e-4));
        expect(contour.rawAbsoluteElevation, closeTo(502.5, 1e-4));
      },
    );

    test(
      'planHits prioritizes SpotZ over enclosing terrain boundary and flat pad interior',
      () {
        var project = ArchitectProject.starterWithCatalog(
          name: 'SpotZ Pick Priority',
          storeyCount: 1,
        );
        project = project
            .copyWith(activeStoreyId: project.siteStorey!.id)
            .copyWith(
              existingTerrain: const ArchitectTerrainSurface(
                state: ArchitectTerrainState.existing,
                datumElevation: 100.0,
                boundaries: [
                  ArchitectTerrainBoundary(
                    id: 'bnd_outer',
                    polygon: [
                      Offset(0, 0),
                      Offset(40, 0),
                      Offset(40, 40),
                      Offset(0, 40),
                    ],
                  ),
                  ArchitectTerrainBoundary(
                    id: 'pad_1',
                    polygon: [
                      Offset(10, 10),
                      Offset(20, 10),
                      Offset(20, 20),
                      Offset(10, 20),
                    ],
                    isFlatPad: true,
                    hostBoundaryId: 'bnd_outer',
                  ),
                ],
                spots: [
                  ArchitectTerrainSpot(
                    id: 'terr_spot_1',
                    position: Offset(15, 15),
                    elevation: 2.5,
                    rawAbsoluteElevation: 102.5,
                    hostBoundaryId: 'bnd_outer',
                  ),
                  ArchitectTerrainSpot(
                    id: 'terr_spot_2',
                    position: Offset(30, 30),
                    elevation: 4.0,
                    rawAbsoluteElevation: 104.0,
                    hostBoundaryId: 'bnd_outer',
                  ),
                ],
              ),
            );
        final tool = ArchitectElementTool();
        addTearDown(tool.dispose);

        // Zoomed-out site scale (10 px/m => touch tolerance 2.2m); tap 0.8m from spot_1 (> 0.2m & > 0.4m).
        final hitsOnPad = ArchitectSelectionCandidates.planHits(
          project,
          tool,
          const Offset(15.8, 15.0),
          10.0,
          allowed: (_) => true,
        );
        expect(hitsOnPad.first, 'terr_spot_1');
        expect(hitsOnPad, containsAllInOrder(['terr_spot_1', 'pad_1', 'bnd_outer']));

        // Exact hit within 0.40m on outer boundary also picks SpotZ first.
        final hitsOnOuter = ArchitectSelectionCandidates.planHits(
          project,
          tool,
          const Offset(30.25, 30.0),
          20.0,
          allowed: (_) => true,
        );
        expect(hitsOnOuter.first, 'terr_spot_2');
        expect(hitsOnOuter, containsAllInOrder(['terr_spot_2', 'bnd_outer']));
      },
    );

    test(
      'MoveArchitectElement moves manual SpotZ and updates hostBoundaryId; deleteSelected removes it',
      () {
        var project = ArchitectProject.starterWithCatalog(
          name: 'SpotZ Move & Delete',
          storeyCount: 1,
        );
        final siteId = project.siteStorey!.id;
        project = project
            .copyWith(activeStoreyId: siteId)
            .copyWith(
              existingTerrain: const ArchitectTerrainSurface(
                state: ArchitectTerrainState.existing,
                boundaries: [
                  ArchitectTerrainBoundary(
                    id: 'bnd_1',
                    polygon: [
                      Offset(0, 0),
                      Offset(10, 0),
                      Offset(10, 10),
                      Offset(0, 10),
                    ],
                  ),
                  ArchitectTerrainBoundary(
                    id: 'bnd_2',
                    polygon: [
                      Offset(15, 0),
                      Offset(25, 0),
                      Offset(25, 10),
                      Offset(15, 10),
                    ],
                  ),
                ],
                spots: [
                  ArchitectTerrainSpot(
                    id: 'terr_spot_1',
                    position: Offset(5, 5),
                    elevation: 1.2,
                    hostBoundaryId: 'bnd_1',
                  ),
                  ArchitectTerrainSpot(
                    id: 'terr_spot_2',
                    position: Offset(2, 2),
                    elevation: 0.8,
                    hostBoundaryId: 'bnd_1',
                  ),
                ],
              ),
            );

        // Move spot inside same boundary -> keeps hostBoundaryId
        final movedInside = MoveArchitectElement(
          storeyId: siteId,
          elementId: 'terr_spot_1',
          delta: const Offset(2, 1),
        ).apply(project);
        final spotInside = movedInside.existingTerrain.spots.first;
        expect(spotInside.position, const Offset(7, 6));
        expect(spotInside.hostBoundaryId, 'bnd_1');

        // Move spot into second outer boundary -> updates hostBoundaryId to bnd_2
        final movedOther = MoveArchitectElement(
          storeyId: siteId,
          elementId: 'terr_spot_1',
          delta: const Offset(15, 0),
        ).apply(movedInside);
        final spotOther = movedOther.existingTerrain.spots.first;
        expect(spotOther.position, const Offset(22, 6));
        expect(spotOther.hostBoundaryId, 'bnd_2');

        // Move spot outside both boundaries -> clears hostBoundaryId
        final movedOutside = MoveArchitectElement(
          storeyId: siteId,
          elementId: 'terr_spot_1',
          delta: const Offset(30, 30),
        ).apply(movedOther);
        final spotOutside = movedOutside.existingTerrain.spots.first;
        expect(spotOutside.position, const Offset(52, 36));
        expect(spotOutside.hostBoundaryId, isNull);

        // Delete only terr_spot_1
        final afterDelete = ArchitectLandscapeTool.deleteSelected(
          project: movedOutside,
          selectedIds: const {'terr_spot_1'},
        );
        expect(afterDelete.existingTerrain.spots.map((s) => s.id), ['terr_spot_2']);
        expect(afterDelete.existingTerrain.boundaries, hasLength(2));
      },
    );

    test(
      'ArchitectTerrainSpot.isManualSpot filters manual spots and 3D layout offsets phone handles',
      () {
        const manualSpot = ArchitectTerrainSpot(
          id: 'terr_spot_1',
          position: Offset(4, 4),
          elevation: 1.5,
          rawAbsoluteElevation: 101.5,
        );
        const holeCornerSpot = ArchitectTerrainSpot(
          id: 'terr_spot_9_pt_0',
          position: Offset(2, 2),
          elevation: 0.5,
        );
        const crestSpot = ArchitectTerrainSpot(
          id: 'terr_crest_1',
          position: Offset(3, 3),
          elevation: 2.0,
        );
        const surveySpot = ArchitectTerrainSpot(
          id: 'terr_topo_pt_1',
          position: Offset(6, 6),
          elevation: 0.9,
          manual: false,
        );
        const explicitManualSpot = ArchitectTerrainSpot(
          id: 'custom_pt_99',
          position: Offset(5, 5),
          elevation: 2.2,
          manual: true,
        );

        expect(manualSpot.isManualSpot, isTrue);
        expect(explicitManualSpot.isManualSpot, isTrue);
        expect(holeCornerSpot.isManualSpot, isFalse);
        expect(crestSpot.isManualSpot, isFalse);
        expect(surveySpot.isManualSpot, isFalse);

        final project = ArchitectProject.starterWithCatalog(
          name: '3D SpotZ Layout',
          storeyCount: 1,
        ).copyWith(
          existingTerrain: const ArchitectTerrainSurface(
            state: ArchitectTerrainState.existing,
            datumElevation: 100.0,
            spots: [manualSpot, holeCornerSpot, crestSpot, surveySpot],
          ),
          proposedTerrain: const ArchitectTerrainSurface(
            state: ArchitectTerrainState.proposed,
            datumElevation: 100.0,
            spots: [
              ArchitectTerrainSpot(
                id: 'prop_spot_2',
                position: Offset(8, 8),
                elevation: 2.0,
                rawAbsoluteElevation: 102.0,
              ),
            ],
          ),
        );

        const viewportSize = Size(400, 700);
        final projection = Cad3DProjection(
          camera: Cad3DCamera()..setPreset(Cad3DViewPreset.isometric),
          bounds: BoundingBox3D.fromPoints([
            Vector3(0, 0, -1),
            Vector3(10, 10, 4),
          ]),
          viewport: viewportSize,
        );

        final phoneExistingOnly = Architect3dAnnotationPainter.layoutSpotMarkers(
          projection: projection,
          project: project,
          size: viewportSize,
          compactTouch: true,
          stateFilter: ArchitectTerrainState.existing,
        );
        expect(phoneExistingOnly.map((m) => m.spot.id), ['terr_spot_1']);
        final phoneDist =
            (phoneExistingOnly.single.handle - phoneExistingOnly.single.anchor)
                .distance;
        expect(phoneDist, greaterThanOrEqualTo(30.0));

        final desktopAll = Architect3dAnnotationPainter.layoutSpotMarkers(
          projection: projection,
          project: project,
          size: viewportSize,
          compactTouch: false,
          stateFilter: null,
        );
        expect(desktopAll.map((m) => m.spot.id), ['prop_spot_2', 'terr_spot_1']);
        final desktopDist =
            (desktopAll.first.handle - desktopAll.first.anchor).distance;
        expect(desktopDist, lessThan(30.0));
      },
    );
  });
}
