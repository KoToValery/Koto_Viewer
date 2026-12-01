import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/material.dart' show FilledButton, Icons, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_door.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/models/architect_zone.dart';
import 'package:kotoview/src/features/architect/rendering/architect_snap_geometry.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_drawing_publisher.dart';
import 'package:kotoview/src/features/architect/services/architect_landscape_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_selection_candidates.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_composer.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_layout.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tools;
import 'architect_workspace_interaction_test.dart' as workspace;

void main() {
  group('Dedicated Terrain / Site Plan (План Терен)', () {
    testWidgets('terrain properties move the contour to the other surface', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final starter = ArchitectProject.starterWithCatalog(
        name: 'Terrain classification',
        storeyCount: 1,
        groundHeight: 3,
        typicalHeight: 3,
      );
      const contour = ArchitectTerrainContour(
        id: 'classified-contour',
        points: [Offset(-4, 0), Offset(4, 0)],
        elevation: 2,
        rawAbsoluteElevation: 102,
      );
      final model = ArchitectCommandController(
        starter.copyWith(
          activeStoreyId: starter.siteStorey!.id,
          existingTerrain: const ArchitectTerrainSurface(
            datumElevation: 100,
            contours: [contour],
          ),
          proposedTerrain: const ArchitectTerrainSurface(
            datumElevation: 200,
            state: ArchitectTerrainState.proposed,
          ),
        ),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await tools.choose(tester, Icons.near_me_outlined);
      await tester.pumpAndSettle();
      await workspace.wallTap(tester, Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-selection-properties')));
      await tester.pumpAndSettle();

      final l = lookupAppLocalizations(const Locale('en'));
      final dialog = find.byKey(const ValueKey('architect-terrain-properties'));
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(l.architectTerrainContourPropertiesTitle),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('architect-contour-prop-elevation')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('architect-contour-prop-major')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('architect-contour-prop-closed')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('architect-contour-prop-elevation')),
      );
      await tester.pumpAndSettle();
      for (final key in ['1', '0', '5', '.', '5']) {
        await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('architect-contour-prop-major')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: dialog, matching: find.text(l.architectTerrainStateProposed)));
      await tester.pumpAndSettle();
      expect(model.project.existingTerrain.contours, hasLength(1));
      await tester.tap(find.descendant(of: dialog, matching: find.widgetWithText(FilledButton, l.applyAction)));
      await tester.pumpAndSettle();
      expect(model.project.existingTerrain.contours, isEmpty);
      final proposed = model.project.proposedTerrain;
      expect(proposed.contours.single.id, contour.id);
      expect(proposed.contours.single.isMajor, isTrue);
      // Moving between surfaces preserves relative elevation above the target datum (200 + 5.5 = 205.5).
      expect(proposed.contours.single.rawAbsoluteElevation, closeTo(205.5, 1e-4));
      expect(proposed.contours.single.points, contour.points);
      expect(proposed.contours.single.effectiveRelative(proposed.datumElevation), closeTo(5.5, 1e-4));

      // Deleting the selected contour removes it cleanly and supports undo
      await tester.tap(find.byKey(const ValueKey('architect-selection-delete')));
      await tester.pumpAndSettle();
      expect(model.project.proposedTerrain.contours, isEmpty);
      expect(model.project.existingTerrain.contours, isEmpty);
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.proposedTerrain.contours.single.id, contour.id);
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.proposedTerrain.contours, isEmpty);
      expect(model.project.existingTerrain.contours.single.id, contour.id);
      expect(tester.takeException(), isNull);
    });

    testWidgets('deleting a selected terrain boundary removes it and supports undo', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final starter = ArchitectProject.starterWithCatalog(
        name: 'Terrain delete test',
        storeyCount: 1,
        groundHeight: 3,
        typicalHeight: 3,
      );
      const boundary = ArchitectTerrainBoundary(
        id: 'bnd-del',
        polygon: [
          Offset(-4, -4),
          Offset(4, -4),
          Offset(4, 4),
          Offset(-4, 4),
        ],
        autoInterpolateElevation: true,
      );
      final model = ArchitectCommandController(
        starter.copyWith(
          activeStoreyId: starter.siteStorey!.id,
          existingTerrain: const ArchitectTerrainSurface(
            boundaries: [boundary],
          ),
        ),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await tools.choose(tester, Icons.near_me_outlined);
      await tester.pumpAndSettle();
      await workspace.wallTap(tester, const Offset(0, -4));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-selection-delete')));
      await tester.pumpAndSettle();
      expect(model.project.existingTerrain.boundaries, isEmpty);
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.existingTerrain.boundaries.single.id, boundary.id);
      expect(tester.takeException(), isNull);
    });

    testWidgets('freehand terrain drafting snaps to first point and closes boundary', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final starter = ArchitectProject.starterWithCatalog(
        name: 'Terrain snap start test',
        storeyCount: 1,
        groundHeight: 3,
        typicalHeight: 3,
      );
      final model = ArchitectCommandController(
        starter.copyWith(activeStoreyId: starter.siteStorey!.id),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);

      await tester.tap(find.byKey(const ValueKey('architect-tool-category')));
      await tester.pumpAndSettle();
      final landscapeCat = find.byKey(
        const ValueKey('architect-category-landscape'),
      );
      await tester.ensureVisible(landscapeCat);
      await tester.tap(landscapeCat);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-tool-terrain')));
      await tester.pumpAndSettle();

      await workspace.wallTap(tester, const Offset(1, 1));
      await workspace.wallTap(tester, const Offset(5, 1));
      await workspace.wallTap(tester, const Offset(5, 5));
      expect(model.project.existingTerrain.boundaries, isEmpty);

      // Tap near the first point (1, 1) -> snaps to first point and closes the boundary!
      await workspace.wallTap(tester, const Offset(1.15, 1.12));
      await tester.pumpAndSettle();

      expect(model.project.existingTerrain.boundaries, hasLength(1));
      expect(model.project.existingTerrain.boundaries.single.polygon, hasLength(3));
      expect(tester.takeException(), isNull);
    });

    test(
      'starter factories and ensureSiteStorey create storey_site automatically and protect it from floor math/deletion',
      () {
        final starter = ArchitectProject.starterWithCatalog(
          name: 'Site Project',
          storeyCount: 2,
          groundHeight: 3.0,
          typicalHeight: 2.8,
        );

        expect(starter.siteStorey, isNotNull);
        expect(starter.siteStorey!.isSite, isTrue);
        expect(starter.siteStorey!.isBuildingStorey, isFalse);
        expect(starter.orderedPlanStoreys.first.id, starter.roofStorey!.id);
        expect(starter.orderedPlanStoreys.last.id, starter.siteStorey!.id);
        expect(starter.highestWallStorey!.isBuildingStorey, isTrue);

        // Adding a storey above ignores siteStorey elevation/order and preserves it at the bottom.
        final withThird = starter.addStoreyAbove(height: 2.8);
        expect(withThird.orderedPlanStoreys.last.id, starter.siteStorey!.id);
        expect(withThird.roofStorey!.elevation, closeTo(8.6, 1e-4));

        // Deleting storey_site is disallowed.
        final afterDeleteAttempt = withThird.deleteStorey(starter.siteStorey!.id);
        expect(afterDeleteAttempt.siteStorey, isNotNull);
      },
    );

    test(
      'terrain contours and boundaries are hidden and non-selectable on ±0.00, underground levels, and roof plan',
      () {
        final basement = const ArchitectStorey(
          id: 'basement',
          name: '-2.80',
          elevation: -2.80,
          height: 2.80,
        );
        final ground = ArchitectStorey(
          id: 'ground',
          name: '±0.00',
          elevation: 0.0,
          height: 3.0,
          walls: const [
            ArchitectWall(
              id: 'w1',
              startPoint: Offset(0, 0),
              endPoint: Offset(6, 0),
              thickness: 0.25,
            ),
            ArchitectWall(
              id: 'w2',
              startPoint: Offset(6, 0),
              endPoint: Offset(6, 4),
              thickness: 0.25,
            ),
            ArchitectWall(
              id: 'w3',
              startPoint: Offset(6, 4),
              endPoint: Offset(0, 4),
              thickness: 0.25,
            ),
            ArchitectWall(
              id: 'w4',
              startPoint: Offset(0, 4),
              endPoint: Offset(0, 0),
              thickness: 0.25,
            ),
          ],
        );

        final project = ArchitectProject(
          id: 'p_vis',
          name: 'Visibility Test',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          storeys: [basement, ground],
          activeStoreyId: 'ground',
          proposedTerrain: const ArchitectTerrainSurface(
            state: ArchitectTerrainState.proposed,
            contours: [
              ArchitectTerrainContour(
                id: 'cnt_1',
                points: [Offset(-4, 2), Offset(10, 2)],
                elevation: 0.5,
              ),
            ],
            boundaries: [
              ArchitectTerrainBoundary(
                id: 'bnd_1',
                polygon: [
                  Offset(-5, -5),
                  Offset(12, -5),
                  Offset(12, 10),
                  Offset(-5, 10),
                ],
                elevation: 0.0,
              ),
            ],
          ),
        ).ensureRoofStorey().ensureSiteStorey();

        final l = lookupAppLocalizations(const Locale('bg'));

        // On ±0.00, underground (-2.80), and Roof: no contour text / no hit test / no terrain candidate tools.
        for (final storeyId in [
          'ground',
          'basement',
          project.roofStorey!.id,
        ]) {
          final scoped = project.copyWith(activeStoreyId: storeyId);
          expect(
            ArchitectLandscapeTool.hitTestLandscapeElement(
              project: scoped,
              storey: scoped.activeStorey,
              worldPoint: const Offset(3, 2),
              hitTolerance: 0.5,
            ),
            isNull,
          );
          expect(
            ArchitectSelectionCandidates.tools(scoped).containsKey('cnt_1'),
            isFalse,
          );
          final scene = ArchitectDrawingPublisher.build(
            scoped,
            ArchitectSavedDrawing(
              id: 'plan:$storeyId',
              sourceId: storeyId,
              kind: ArchitectDrawingKind.plan,
              roof: storeyId == project.roofStorey!.id,
            ),
            100,
            l,
          );
          final siteTexts = scene.operations
              .whereType<ArchitectVectorText>()
              .where((t) => t.sources.contains('cnt_1'));
          expect(siteTexts, isEmpty);
        }

        // On storey_site: contour is hit-tested, listed in selection tools, and rendered.
        final onSite = project.copyWith(activeStoreyId: project.siteStorey!.id);
        expect(
          ArchitectLandscapeTool.hitTestLandscapeElement(
            project: onSite,
            storey: onSite.activeStorey,
            worldPoint: const Offset(3, 2),
            hitTolerance: 0.5,
          ),
          'cnt_1',
        );
        expect(
          ArchitectSelectionCandidates.tools(onSite).containsKey('cnt_1'),
          isTrue,
        );
        final siteScene = ArchitectDrawingPublisher.build(
          onSite,
          ArchitectSavedDrawing(
            id: 'plan:${onSite.siteStorey!.id}',
            sourceId: onSite.siteStorey!.id,
            kind: ArchitectDrawingKind.plan,
            sitePlan: true,
          ),
          200,
          l,
        );
        final siteTexts = siteScene.operations
            .whereType<ArchitectVectorText>()
            .where((t) => t.sources.contains('cnt_1'));
        expect(siteTexts, isNotEmpty);
      },
    );

    test(
      'site plan renders exterior building outline, exterior door entrance marker, and dashed erker/balcony without roof lines',
      () {
        const entranceDoor = ArchitectDoor(
          id: 'door_ent_1',
          wallId: 'w_south',
          offsetRatio: 0.5,
          width: 1.0,
          uuid: 'u_door_1',
        );
        final basement = const ArchitectStorey(
          id: 'basement',
          name: '-2.80',
          elevation: -2.80,
          height: 2.80,
          walls: [
            ArchitectWall(
              id: 'bw1',
              startPoint: Offset(-1, -1),
              endPoint: Offset(7, -1),
              thickness: 0.25,
            ),
          ],
        );
        final ground = ArchitectStorey(
          id: 'ground',
          name: '±0.00',
          elevation: 0.0,
          height: 3.0,
          walls: [
            ArchitectWall(
              id: 'w_south',
              startPoint: const Offset(0, 0),
              endPoint: const Offset(6, 0),
              thickness: 0.25,
              doors: const [entranceDoor],
            ),
            const ArchitectWall(
              id: 'w_east',
              startPoint: Offset(6, 0),
              endPoint: Offset(6, 4),
              thickness: 0.25,
            ),
            const ArchitectWall(
              id: 'w_north',
              startPoint: Offset(6, 4),
              endPoint: Offset(0, 4),
              thickness: 0.25,
            ),
            const ArchitectWall(
              id: 'w_west',
              startPoint: Offset(0, 4),
              endPoint: Offset(0, 0),
              thickness: 0.25,
            ),
          ],
        );
        final upper = ArchitectStorey(
          id: 'upper',
          name: '+3.00',
          elevation: 3.0,
          height: 2.80,
          zones: [
            ArchitectZone(
              id: 'z_balcony',
              name: 'Балкон',
              category: ArchitectZoneCategory.terrace,
              polygon: const [
                Offset(1, 4),
                Offset(5, 4),
                Offset(5, 5.5),
                Offset(1, 5.5),
              ],
            ),
          ],
        );
        final roofStorey = ArchitectStorey(
          id: 'storey_roof',
          name: 'Покривни линии',
          elevation: 5.80,
          isRoof: true,
          roofs: [
            ArchitectRoofPlane(
              id: 'roof_1',
              storeyId: 'storey_roof',
              points: const [
                Offset(-0.6, -0.6),
                Offset(6.6, -0.6),
                Offset(6.6, 4.6),
                Offset(-0.6, 4.6),
              ],
              eavesOverhang: 0.6,
            ),
          ],
        );

        final project = ArchitectProject(
          id: 'p_underlay',
          name: 'Site Underlay',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          storeys: [basement, ground, upper, roofStorey],
          activeStoreyId: 'ground',
        ).ensureSiteStorey();

        final onSite = project.copyWith(activeStoreyId: project.siteStorey!.id);
        final l = lookupAppLocalizations(const Locale('bg'));
        final drawing = ArchitectSavedDrawing(
          id: 'plan:${onSite.siteStorey!.id}',
          sourceId: onSite.siteStorey!.id,
          kind: ArchitectDrawingKind.plan,
          sitePlan: true,
          scale: 200,
        );

        final scene = ArchitectDrawingPublisher.build(onSite, drawing, 200, l);
        final paths = scene.operations.whereType<ArchitectVectorPath>().toList();

        // 1. Exterior ground building outline is drawn (not basement wall bw1).
        final outlines = paths
            .where((op) => op.role == 'siteBuildingOutline')
            .toList();
        expect(outlines, isNotEmpty);
        expect(outlines.first.sources.contains('w_south'), isTrue);
        expect(outlines.first.sources.contains('bw1'), isFalse);

        // 2. Entrance door on exterior wall is marked.
        final entrances = paths
            .where((op) => op.role == 'siteEntrance')
            .toList();
        expect(entrances, isNotEmpty);
        expect(entrances.first.sources, contains('door_ent_1'));

        // 3. Upper balcony / erker overhang is drawn with dashed overhang role.
        final overhangs = paths.where((op) => op.role == 'overhang').toList();
        expect(overhangs, isNotEmpty);

        // 4. Roof lines and roof overhead are NOT drawn on the site plan.
        expect(
          paths.where((op) => op.role == 'roofOverhead' || op.sources.contains('roof_1')),
          isEmpty,
        );

        // 5. Snap geometry on site plan exposes ground building walls & corners.
        final snap = ArchitectSnapGeometry.of(onSite);
        final nearbyCorner = snap.query(const Offset(0, 0), 0.3);
        expect(nearbyCorner, isNotEmpty);

        // 6. Saved drawing serialization & localized sheet drawing title.
        final restored = ArchitectSavedDrawing.fromJson(drawing.toJson());
        expect(restored.sitePlan, isTrue);
        expect(restored.scale, 200);
        expect(ArchitectSheetLayout.drawingName(restored, l), l.architectSitePlan);
      },
    );

    test('site sheet masks terrain and separates annotation visibility', () {
      final starter = ArchitectProject.starterWithCatalog(
        name: 'Site sheet',
        storeyCount: 1,
      );
      final site = starter.siteStorey!;
      final ground = starter.storeys.firstWhere((s) => s.isBuildingStorey);
      const perimeter = [
        Offset(0, 0),
        Offset(4, 0),
        Offset(4, 4),
        Offset(0, 4),
      ];
      final project = starter
          .updateStorey(
            ground.copyWith(
              walls: [
                for (var i = 0; i < perimeter.length; i++)
                  ArchitectWall(
                    id: 'wall-$i',
                    startPoint: perimeter[i],
                    endPoint: perimeter[(i + 1) % perimeter.length],
                  ),
              ],
            ),
          )
          .updateStorey(
            site.copyWith(
              pathways: const [
                ArchitectPathway(
                  id: 'path',
                  points: [Offset(7, 0), Offset(7, 4)],
                  width: 2,
                ),
              ],
              annotations: const [
                ArchitectAnnotation(
                  id: 'text',
                  position: Offset.zero,
                  text: 'T',
                ),
                ArchitectAnnotation(
                  id: 'note',
                  position: Offset(8, 8),
                  text: 'N',
                  hasLeader: true,
                  leaderArrowPoint: Offset(9, 9),
                ),
              ],
              elevationMarkers: const [
                ArchitectElevationMarker(
                  id: 'level',
                  position: Offset(9, 3),
                  elevation: 3,
                ),
              ],
            ),
          )
          .copyWith(
            existingTerrain: const ArchitectTerrainSurface(
              id: 'terrain',
              state: ArchitectTerrainState.existing,
              contours: [
                ArchitectTerrainContour(
                  id: 'contour',
                  points: [Offset(-8, 2), Offset(28, 2)],
                  elevation: 2,
                  isMajor: true,
                ),
              ],
            ),
          );
      final l = lookupAppLocalizations(const Locale('en'));
      final drawing = ArchitectSavedDrawing(
        id: 'site',
        sourceId: site.id,
        kind: ArchitectDrawingKind.plan,
      );
      final withDrawing = project.copyWith(
        document: ArchitectDocument(drawings: [drawing]),
      );
      const placement = ArchitectDrawingPlacement(
        id: 'placement',
        drawingId: 'site',
        frame: Rect.fromLTWH(0, 0, 250, 150),
        anchor: Offset.zero,
        scale: 200,
        rotation: 30,
        orientation: ArchitectPlacementOrientation.custom,
      );
      final source = ArchitectSheetComposer.placementContent(
        withDrawing,
        placement,
        l,
        sourceCoordinates: true,
      );
      final contour = source.operations
          .whereType<ArchitectVectorPath>()
          .singleWhere((op) => op.role == 'terrainContour');
      expect(contour.clip!.contains(const Offset(10, 10)), isFalse);
      expect(contour.clip!.contains(const Offset(35, 10)), isFalse);
      // The curb is included in the exclusion.
      expect(contour.clip!.contains(const Offset(40.25, 10)), isFalse);
      expect(contour.clip!.contains(const Offset(50, 10)), isTrue);
      final texts = source.operations.whereType<ArchitectVectorText>().toList();
      Iterable<ArchitectVectorText> ofRole(String role) =>
          texts.where((op) => op.role == role);
      expect(ofRole('contourLevel'), isNotEmpty);
      for (final label in ofRole('contourLevel')) {
        expect(label.rotation, closeTo(-math.pi / 6, 1e-6));
        expect(
          label.size * ArchitectDrawingScale.fontCapRatio,
          closeTo(1.1, 1e-6),
        );
        expect(label.text, isNot(contains('[M]')));
      }
      expect(ofRole('leaderNote').single.text, 'N');
      expect(ofRole('ordinary').single.text, 'T');
      expect(ofRole('siteAxis'), isNotEmpty);
      for (final axis in ofRole('siteAxis')) {
        expect(
          axis.size * ArchitectDrawingScale.fontCapRatio,
          closeTo(1.25, 1e-6),
        );
      }
      expect(
        ofRole('projectLevel').single.size * ArchitectDrawingScale.fontCapRatio,
        closeTo(1.35, 1e-6),
      );
      final filtered = ArchitectSheetComposer.placementContent(
        withDrawing,
        placement.copyWith(
          visibilityOverrides: {
            'axes': false,
            'annotations': false,
            'leaderNotes': true,
            'markers': false,
            'contourLevels': false,
          },
        ),
        l,
      );
      final filteredTexts = filtered.operations
          .whereType<ArchitectVectorText>();
      expect(filteredTexts.map((op) => op.role), ['leaderNote']);
      expect(
        filtered.operations.any((op) => op.role == 'terrainContour'),
        isTrue,
      );
    });

    test(
      'CutArchitectContourOpening, UpdateArchitectPolygon holes, and InsertArchitectElementPoint support terrain boundaries and contours',
      () {
        final starter = ArchitectProject.starterWithCatalog(
          name: 'Terrain polygon ops',
          storeyCount: 1,
        );
        final site = starter.siteStorey!;
        const bnd = ArchitectTerrainBoundary(
          id: 'terr_outer',
          polygon: [Offset(-6, -6), Offset(6, -6), Offset(6, 6), Offset(-6, 6)],
        );
        const openContour = ArchitectTerrainContour(
          id: 'terr_cnt_open',
          points: [Offset(-5, 0), Offset(5, 0)],
          elevation: 1.0,
          closed: false,
        );
        final project = starter.copyWith(
          activeStoreyId: site.id,
          proposedTerrain: const ArchitectTerrainSurface(
            state: ArchitectTerrainState.proposed,
            boundaries: [bnd],
            contours: [openContour],
          ),
        );

        expect(CutArchitectContourOpening.target(site, bnd.id), isNull);
        final host = CutArchitectContourOpening.targetInProject(project, bnd.id);
        expect(host, isNotNull);
        expect(host!.$1, bnd.polygon);
        expect(host.$2, isEmpty);

        const holePoly = [
          Offset(-2, -2),
          Offset(2, -2),
          Offset(2, 2),
          Offset(-2, 2),
        ];
        final withHole = CutArchitectContourOpening(
          storeyId: site.id,
          elementId: bnd.id,
          polygon: holePoly,
        ).apply(project);
        expect(withHole.proposedTerrain.boundaries, hasLength(2));
        final holeBnd = withHole.proposedTerrain.boundaries.last;
        expect(holeBnd.isHole, isTrue);
        expect(holeBnd.polygon, holePoly);
        // Cutting an opening creates an editable spot elevation at each corner
        expect(withHole.proposedTerrain.spots, hasLength(4));
        expect(
          withHole.proposedTerrain.spots.map((s) => s.position),
          containsAll(holePoly),
        );

        final hostWithHole =
            CutArchitectContourOpening.targetInProject(withHole, bnd.id);
        expect(hostWithHole!.$2, hasLength(1));

        // Editing holeIndex 0 updates the hole boundary and syncs corner spots
        const resizedHole = [
          Offset(-3, -2),
          Offset(2, -2),
          Offset(2, 2),
          Offset(-3, 2),
        ];
        final editedHoleProj = UpdateArchitectPolygon(
          storeyId: site.id,
          elementId: bnd.id,
          polygon: resizedHole,
          holeIndex: 0,
        ).apply(withHole);
        expect(editedHoleProj.proposedTerrain.boundaries.first.polygon, bnd.polygon);
        expect(editedHoleProj.proposedTerrain.boundaries.last.polygon, resizedHole);
        expect(
          editedHoleProj.proposedTerrain.spots.map((s) => s.position),
          containsAll(resizedHole),
        );

        // Deleting the opening also removes its generated corner spots
        final afterDeleteHole = ArchitectLandscapeTool.deleteSelected(
          project: editedHoleProj,
          selectedIds: {holeBnd.id},
        );
        expect(afterDeleteHole.proposedTerrain.boundaries, hasLength(1));
        expect(afterDeleteHole.proposedTerrain.spots, isEmpty);

        // InsertArchitectElementPoint inserts a vertex on both closed terrain boundaries and open contours,
        // and inserting a new point on a terrain hole adds a new editable spot at that vertex
        final withNewHolePt = InsertArchitectElementPoint(
          storeyId: site.id,
          elementId: bnd.id,
          point: const Offset(0, -2),
          holeIndex: 0,
          newElementId: 'pt_hole',
        ).apply(withHole);
        expect(withNewHolePt.proposedTerrain.boundaries.last.polygon, hasLength(5));
        expect(withNewHolePt.proposedTerrain.spots, hasLength(5));
        expect(
          withNewHolePt.proposedTerrain.spots.any(
            (s) => (s.position - const Offset(0, -2)).distance < 1e-4,
          ),
          isTrue,
        );

        expect(
          InsertArchitectElementPoint.pathOf(site, bnd.id, project: withHole),
          isNotNull,
        );
        final withNewBndPt = InsertArchitectElementPoint(
          storeyId: site.id,
          elementId: bnd.id,
          point: const Offset(0, -6),
          newElementId: 'pt_bnd',
        ).apply(withHole);
        expect(withNewBndPt.proposedTerrain.boundaries.first.polygon, hasLength(5));

        final withNewCntPt = InsertArchitectElementPoint(
          storeyId: site.id,
          elementId: openContour.id,
          point: const Offset(0, 0),
          newElementId: 'pt_cnt',
        ).apply(withHole);
        expect(withNewCntPt.proposedTerrain.contours.single.points, hasLength(3));
      },
    );

    testWidgets(
      'flat pad guides match placed vertices and the pad opens as an editable terrain child',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final starter = ArchitectProject.starterWithCatalog(
          name: 'Flat pad editing',
          storeyCount: 1,
        );
        const host = ArchitectTerrainBoundary(
          id: 'host',
          polygon: [Offset.zero, Offset(14, 0), Offset(14, 12), Offset(0, 12)],
        );
        final model = ArchitectCommandController(
          starter.copyWith(
            activeStoreyId: starter.siteStorey!.id,
            proposedTerrain: const ArchitectTerrainSurface(
              state: ArchitectTerrainState.proposed,
              datumElevation: 100,
              boundaries: [host],
              contours: [
                ArchitectTerrainContour(
                  id: 'grade-contour',
                  points: [Offset(1, 2.08), Offset(7, 2.08)],
                  elevation: -1,
                ),
              ],
            ),
          ),
        );
        addTearDown(model.dispose);
        await workspace.open(tester, model);
        workspace
            .camera(tester)
            .fit(const Rect.fromLTWH(0, 0, 14, 12), padding: 110);
        await tester.pumpAndSettle();
        final l = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.byKey(const ValueKey('architect-tool-category')));
        await tester.pumpAndSettle();
        final landscape = find.byKey(const ValueKey('architect-category-landscape'));
        await tester.ensureVisible(landscape);
        await tester.tap(landscape);
        await tester.pumpAndSettle();
        final padTool = find.byKey(const ValueKey('architect-tool-terrainPad'));
        await tester.ensureVisible(padTool);
        await tester.tap(padTool);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('architect-terrain-pad-elevation')), findsOneWidget);
        expect(find.byKey(const ValueKey('architect-terrain-datum')), findsNothing);

        await workspace.wallTap(tester, const Offset(2, 2));
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(
          location: workspace.screen(tester, const Offset(6, 2.05)),
        );
        await mouse.moveTo(workspace.screen(tester, const Offset(6, 2.04)));
        await tester.pump();
        expect(workspace.overlay(tester).magneticGuides, isNotEmpty);
        await workspace.wallTap(tester, const Offset(6, 2.04));
        await workspace.wallTap(tester, const Offset(6.04, 5));
        await mouse.moveTo(workspace.screen(tester, const Offset(2.04, 4.2)));
        await tester.pump();
        expect(workspace.overlay(tester).magneticGuides, isNotEmpty);
        await workspace.wallTap(tester, const Offset(2.04, 4.2));
        await workspace.wallTap(tester, const Offset(2, 2));
        await mouse.removePointer();
        await tester.pumpAndSettle();

        ArchitectTerrainBoundary pad() => model
            .project
            .proposedTerrain
            .boundaries
            .singleWhere((b) => b.isFlatPad);
        expect(pad().hostBoundaryId, host.id);
        expect(pad().polygon, hasLength(4));
        expect(pad().polygon.first.dy, closeTo(2, 1e-6));
        expect(pad().polygon[1].dy, closeTo(pad().polygon[0].dy, 1e-6));
        expect(pad().polygon[2].dx, closeTo(pad().polygon[1].dx, 1e-6));
        expect(pad().polygon[3].dx, closeTo(pad().polygon[0].dx, 1e-6));
        expect(
          find.byKey(const ValueKey('architect-polygon-angle-lock')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('architect-selection-new-point')),
          findsOneWidget,
        );

        final beforeDrag = pad().polygon;
        final drag = await tester.startGesture(
          workspace.screen(tester, beforeDrag[1]),
        );
        await tester.pump(const Duration(milliseconds: 281));
        await drag.moveTo(workspace.screen(tester, const Offset(7, 2)));
        await tester.pump();
        await drag.up();
        await tester.pumpAndSettle();
        expect(pad().polygon, isNot(beforeDrag));
        expect(pad().hostBoundaryId, host.id);
        expect(
          model.project.proposedTerrain.boundaries.first.polygon,
          host.polygon,
        );
        model.undo();
        await tester.pumpAndSettle();
        expect(pad().polygon, beforeDrag);

        final corner = await tester.startGesture(
          workspace.screen(tester, beforeDrag.last),
        );
        await tester.pump(const Duration(milliseconds: 281));
        await corner.moveTo(
          workspace.screen(tester, const Offset(2.04, 5.04)),
        );
        await tester.pump();
        expect(workspace.overlay(tester).magneticGuides, hasLength(2));
        await corner.up();
        await tester.pumpAndSettle();
        expect(pad().polygon.last.dx, closeTo(2, 1e-6));
        expect(pad().polygon.last.dy, closeTo(5, 1e-6));
        model.undo();
        await tester.pumpAndSettle();

        await workspace.wallTap(tester, const Offset(3.5, 3));
        await tester.pumpAndSettle();
        expect(workspace.overlay(tester).selectedElementId, pad().id);

        final properties = find.byKey(
          const ValueKey('architect-selection-properties'),
        );
        await tester.tap(properties);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('architect-terrain-pad-host')),
          findsOneWidget,
        );
        final elevation = find.byKey(
          const ValueKey('architect-terrain-prop-pad-elevation'),
        );
        final absolute = find.byKey(
          const ValueKey('architect-terrain-prop-pad-absolute-elevation'),
        );
        expect(find.descendant(of: absolute, matching: find.text('100 m')), findsOneWidget);
        await tester.tap(elevation);
        await tester.pumpAndSettle();
        for (final key in ['1', '.', '2']) {
          await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
          await tester.pump();
        }
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await tester.pumpAndSettle();
        expect(find.descendant(of: absolute, matching: find.text('101.2 m')), findsOneWidget);
        final dialog = find.byKey(
          const ValueKey('architect-terrain-properties'),
        );
        await tester.tap(
          find.descendant(of: dialog, matching: find.text(l.applyAction)),
        );
        await tester.pumpAndSettle();
        expect(pad().elevation, closeTo(1.2, 1e-6));
        model.undo();
        await tester.pumpAndSettle();
        expect(pad().elevation, 0);
        model.redo();
        await tester.pumpAndSettle();
        expect(pad().elevation, closeTo(1.2, 1e-6));

        // Select the first crest edge and set its override in the same dialog.
        await workspace.wallTap(tester, const Offset(4, 2));
        await tester.pumpAndSettle();
        await tester.tap(properties);
        await tester.pumpAndSettle();
        final automatic = find.byKey(
          const ValueKey('architect-terrain-edge-automatic'),
        );
        await tester.ensureVisible(automatic);
        await tester.tap(automatic);
        await tester.pumpAndSettle();
        final edgeMode = find.byKey(
          const ValueKey('architect-terrain-selected-edge-transition'),
        );
        await tester.ensureVisible(edgeMode);
        await tester.tap(edgeMode);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.architectTerrainEdgeRetainingWall).last);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(of: dialog, matching: find.text(l.applyAction)),
        );
        await tester.pumpAndSettle();
        expect(pad().edgeTransition, ArchitectTerrainEdgeTransition.automatic);
        expect(pad().edgeOverrides, {
          0: ArchitectTerrainEdgeTransition.retainingWall,
        });

        await tools.choose(tester, Icons.near_me_outlined);
        await workspace.wallTap(tester, const Offset(7, 0));
        await tester.pumpAndSettle();
        await tester.tap(properties);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('architect-terrain-child-pads')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'selecting terrain enables polygon edit handles & bar and exposes active Cut openings in radial menu',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final starter = ArchitectProject.starterWithCatalog(
          name: 'Terrain radial & edit',
          storeyCount: 1,
          groundHeight: 3,
          typicalHeight: 3,
        );
        const bnd = ArchitectTerrainBoundary(
          id: 'terr_bnd_radial',
          polygon: [Offset(0, 0), Offset(8, 0), Offset(8, 6), Offset(0, 6)],
        );
        const hole = [Offset(2, 2), Offset(4, 2), Offset(4, 4), Offset(2, 4)];
        final model = ArchitectCommandController(
          starter.copyWith(
            activeStoreyId: starter.siteStorey!.id,
            existingTerrain: const ArchitectTerrainSurface(
              state: ArchitectTerrainState.existing,
              boundaries: [bnd],
            ),
          ),
        );
        addTearDown(model.dispose);

        await workspace.open(tester, model);
        await tools.choose(tester, Icons.near_me_outlined);
        await tester.pumpAndSettle();

        // Selecting terrain enters polygon edit mode automatically (handles/leader lines + edge bar)
        await workspace.wallTap(tester, const Offset(4, 0));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('architect-polygon-angle-lock')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('architect-selection-new-point')),
          findsOneWidget,
        );

        // Radial/context menu has Cut openings active and cuts an opening into terrain
        await editing.contextHold(tester, const Offset(1, 1));
        final cut = find.byKey(const ValueKey('architect-radial-cutOpening'));
        expect(cut, findsOneWidget);
        await tester.tap(cut);
        await tester.pumpAndSettle();
        for (final pt in hole) {
          await tester.tapAt(workspace.screen(tester, pt));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(const ValueKey('architect-command-apply')));
        await tester.pumpAndSettle();

        expect(model.project.existingTerrain.boundaries, hasLength(2));
        expect(model.project.existingTerrain.boundaries.last.isHole, isTrue);
        // Cutting an opening generated 4 editable spots at its corners, and selecting one lets us set new h
        expect(model.project.existingTerrain.spots, hasLength(4));
        await tools.choose(tester, Icons.near_me_outlined);
        await tester.pumpAndSettle();
        await workspace.wallTap(tester, hole.first);
        await tester.pumpAndSettle();
        final editElevBtn = find.byKey(
          const ValueKey('architect-terrain-edit-elevation'),
        );
        expect(editElevBtn, findsOneWidget);
        await tester.ensureVisible(editElevBtn);
        await tester.tap(editElevBtn);
        await tester.pumpAndSettle();
        for (final key in ['3', '.', '5']) {
          await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
          await tester.pump();
        }
        await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
        await tester.pumpAndSettle();
        expect(
          model.project.existingTerrain.spots.first.elevation,
          closeTo(3.5, 1e-4),
        );
        model.undo();
        model.undo();
        await tester.pumpAndSettle();
        expect(model.project.existingTerrain.boundaries, hasLength(1));
        expect(model.project.existingTerrain.spots, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'selecting a placed terrain object displays the terrain command bar with object commands while Terrain tool shows draw-only commands',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final starter = ArchitectProject.starterWithCatalog(
          name: 'Terrain bar split test',
          storeyCount: 1,
          groundHeight: 3,
          typicalHeight: 3,
        );
        const bnd = ArchitectTerrainBoundary(
          id: 'terr_placed_bar',
          polygon: [Offset(0, 0), Offset(8, 0), Offset(8, 6), Offset(0, 6)],
        );
        final model = ArchitectCommandController(
          starter.copyWith(
            activeStoreyId: starter.siteStorey!.id,
            existingTerrain: const ArchitectTerrainSurface(
              state: ArchitectTerrainState.existing,
              boundaries: [bnd],
            ),
          ),
        );
        addTearDown(model.dispose);

        await workspace.open(tester, model);
        await tools.choose(tester, Icons.near_me_outlined);
        await tester.pumpAndSettle();

        final l = lookupAppLocalizations(const Locale('en'));

        // Select the existing terrain object -> terrain command bar appears with secondary commands
        await workspace.wallTap(tester, const Offset(4, 0));
        await tester.pumpAndSettle();

        final terrainControls = [
          find.text(l.architectTerrainStateExisting),
          find.text(l.architectTerrainStateProposed),
          find.byKey(const ValueKey('architect-terrain-datum')),
          find.byKey(const ValueKey('architect-terrain-contour-interval')),
          find.text(l.architectTerrainModeHole),
        ];
        double? previousX;
        for (final control in terrainControls) {
          expect(control, findsOneWidget);
          final x = tester.getCenter(control).dx;
          if (previousX != null) expect(x, greaterThan(previousX));
          previousX = x;
        }
        expect(find.text(l.architectSiteAlign), findsNothing);
        expect(
          find.byKey(const ValueKey('architect-site-quick-bar')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-site-add-underlay')).hitTestable(),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('architect-terrain-create-proposed')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('architect-terrain-pad-elevation')), findsNothing);
        expect(find.text(l.architectTerrainModeSpot), findsOneWidget);
        expect(find.text(l.architectTerrainModeContour), findsOneWidget);
        expect(find.text(l.architectTerrainModePickContour), findsOneWidget);
        expect(find.text(l.architectTerrainModeBoundary), findsNothing);
        expect(find.text(l.architectTerrainModeBoundaryRect), findsNothing);

        await tester.tap(find.byKey(const ValueKey('architect-tool-category')));
        await tester.pumpAndSettle();
        final landscape = find.byKey(const ValueKey('architect-category-landscape'));
        await tester.ensureVisible(landscape);
        await tester.tap(landscape);
        await tester.pumpAndSettle();

        // Switching to another landscape tool and back to Terrain resets to draw-only commands
        await tester.tap(find.byKey(const ValueKey('architect-tool-contour')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('architect-tool-terrain')));
        await tester.pumpAndSettle();
        expect(find.text(l.architectTerrainStateExisting), findsOneWidget);
        expect(find.text(l.architectTerrainStateProposed), findsOneWidget);
        expect(find.text(l.architectTerrainModeBoundary), findsOneWidget);
        expect(find.text(l.architectTerrainModeBoundaryRect), findsOneWidget);
        expect(find.byKey(const ValueKey('architect-terrain-pad-elevation')), findsNothing);
        expect(find.byKey(const ValueKey('architect-terrain-datum')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'picking or starting a contour inside a selected terrain does not open radial context menu or hijack selection',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final starter = ArchitectProject.starterWithCatalog(
          name: 'Pick contour no context conflict',
          storeyCount: 1,
          groundHeight: 3,
          typicalHeight: 3,
        );
        const bnd = ArchitectTerrainBoundary(
          id: 'terr_placed_pick',
          polygon: [Offset(0, 0), Offset(10, 0), Offset(10, 8), Offset(0, 8)],
        );
        final model = ArchitectCommandController(
          starter.copyWith(
            activeStoreyId: starter.siteStorey!.id,
            existingTerrain: const ArchitectTerrainSurface(
              state: ArchitectTerrainState.existing,
              boundaries: [bnd],
            ),
          ),
        );
        addTearDown(model.dispose);

        await workspace.open(tester, model);
        await tools.choose(tester, Icons.near_me_outlined);
        await tester.pumpAndSettle();

        final l = lookupAppLocalizations(const Locale('en'));

        // 1. Select the placed terrain boundary first
        await workspace.wallTap(tester, const Offset(5, 0));
        await tester.pumpAndSettle();

        // 2. Choose Pick Contour from the selected terrain's command bar
        final pickChip = find.text(l.architectTerrainModePickContour);
        await tester.ensureVisible(pickChip);
        await tester.tap(pickChip);
        await tester.pumpAndSettle();

        // 3. Long touch hold inside the terrain polygon must NOT trigger selection or radial context menu
        final insideScreen = workspace.screen(tester, const Offset(5, 4));
        final holdGesture = await tester.startGesture(
          insideScreen,
          kind: PointerDeviceKind.touch,
        );
        await tester.pump(const Duration(milliseconds: 750));
        await holdGesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(ArchitectRadialMenu), findsNothing);
        expect(
          find.byKey(const ValueKey('architect-terrain-contour-interval')),
          findsOneWidget,
        );

        // 4. Right-click inside the terrain polygon in Pick Contour must NOT open radial menu
        final rightClick = await tester.startGesture(
          insideScreen,
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await rightClick.up();
        await tester.pumpAndSettle();
        expect(find.byType(ArchitectRadialMenu), findsNothing);

        // 5. Switching to manual Contour and starting over the terrain must place contour point (showing Undo/Finish actions) without opening context menu or re-selecting terrain
        final contourChip = find.text(l.architectTerrainModeContour);
        await tester.ensureVisible(contourChip);
        await tester.tap(contourChip);
        await tester.pumpAndSettle();

        await workspace.wallTap(tester, const Offset(3, 4));
        await tester.pumpAndSettle();
        expect(find.byType(ArchitectRadialMenu), findsNothing);
        expect(
          find.byKey(const ValueKey('architect-landscape-undo-point')),
          findsOneWidget,
        );

        // Hold over terrain while contour drafting is active must also NOT open context menu
        final secondHold = await tester.startGesture(
          workspace.screen(tester, const Offset(7, 4)),
          kind: PointerDeviceKind.touch,
        );
        await tester.pump(const Duration(milliseconds: 750));
        await secondHold.up();
        await tester.pumpAndSettle();
        expect(find.byType(ArchitectRadialMenu), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
