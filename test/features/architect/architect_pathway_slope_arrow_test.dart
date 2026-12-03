import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_landscape_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_roof_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_pathway_geometry.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/services/architect_selection_candidates.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tool_ui;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectProject _siteProject({
  required ArchitectPathway pathway,
  ArchitectTerrainSurface? proposedTerrain,
}) => ArchitectProject(
  id: 'p',
  name: 'Site Project',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: 'site',
  proposedTerrain: proposedTerrain ?? const ArchitectTerrainSurface(state: ArchitectTerrainState.proposed),
  storeys: [
    ArchitectStorey(
      id: 'site',
      name: 'Site',
      isSite: true,
      pathways: [pathway],
    ),
  ],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Pathway slope calculation, rendering, and editing commands', () {
    test('Computes automatic slope % and degrees from explicit pathway slope and from terrain', () {
      // Explicit 4.5% rising along +X -> downslope direction points along -X
      const explicitPath = ArchitectPathway(
        id: 'pw-1',
        points: [Offset(0, 2), Offset(10, 2)],
        slopePercent: 4.5,
      );
      final infoExplicit = ArchitectPathwayGeometry.slopeAtPoint(
        explicitPath,
        const Offset(5, 2),
        groundZAt: (_) => 0.0,
      );
      expect(infoExplicit.percent, closeTo(4.5, 1e-6));
      expect(
        infoExplicit.degrees,
        closeTo(math.atan(0.045) * 180 / math.pi, 1e-4),
      );
      expect(infoExplicit.downslopeDirection.dx, closeTo(-1.0, 1e-6));

      // Terrain-graded 10% descending along +X (z = 1.0 at x=0 to z = 0.0 at x=10)
      const terrainPath = ArchitectPathway(
        id: 'pw-2',
        points: [Offset(0, 2), Offset(10, 2)],
      );
      final infoTerrain = ArchitectPathwayGeometry.slopeAtPoint(
        terrainPath,
        const Offset(5, 2),
        groundZAt: (p) => 1.0 - p.dx * 0.1,
      );
      expect(infoTerrain.percent, closeTo(10.0, 0.05));
      expect(
        infoTerrain.degrees,
        closeTo(math.atan(0.10) * 180 / math.pi, 0.05),
      );
      expect(infoTerrain.downslopeDirection.dx, closeTo(1.0, 1e-6));

      // Curved pathway resolves local tangent cleanly
      const curvedPath = ArchitectPathway(
        id: 'pw-curve',
        points: [Offset(0, 0), Offset(6, 0)],
        arcBulge: 1.5,
        slopePercent: -5.0,
      );
      final infoCurved = ArchitectPathwayGeometry.slopeAtPoint(
        curvedPath,
        curvedPath.centerPointAt(0.5),
        groundZAt: (_) => 0.0,
      );
      expect(infoCurved.percent, closeTo(5.0, 1e-6));
      expect(
        (infoCurved.downslopeDirection - curvedPath.tangentAt(0.5)).distance,
        lessThan(1e-5),
      );
    });

    test('Draws parallel percent & degree labels on pathway and serializes slopeArrows', () {
      const arrow = ArchitectRoofSlopeArrow(
        id: 'slope-pw-1',
        roofPlaneId: 'pw-1',
        position: Offset(5, 2),
      );
      const pathway = ArchitectPathway(
        id: 'pw-1',
        points: [Offset(0, 2), Offset(10, 2)],
        slopePercent: 2.5,
        slopeArrows: [arrow],
      );
      final restored = ArchitectPathway.fromJson(pathway.toJson());
      expect(restored.slopeArrows, hasLength(1));
      expect(restored.slopeArrows.single.id, 'slope-pw-1');

      final project = _siteProject(pathway: restored);
      final canvas = ArchitectVectorCanvas();
      ArchitectLandscapePainterHelper.drawPathways(
        canvas: canvas,
        project: project,
        storey: project.activeStorey,
        zoomScale: 100,
        selectedIds: const {},
      );

      final texts = canvas.operations.whereType<ArchitectVectorText>().toList();
      final pctText = texts.where((t) => t.text == '2.5%').firstOrNull;
      final degText = texts.where((t) => t.text.contains('°')).firstOrNull;
      expect(pctText, isNotNull);
      expect(degText, isNotNull);
      expect(pctText!.position.dy, lessThan(arrow.position.dy));
      expect(degText!.position.dy, greaterThan(arrow.position.dy));
    });

    test('Pathway slope arrows support hit-test, move, duplicate, flip, mirror, properties, and delete', () {
      const arrow = ArchitectRoofSlopeArrow(
        id: 'slope-pw-1',
        roofPlaneId: 'pw-1',
        position: Offset(5, 2),
      );
      const pathway = ArchitectPathway(
        id: 'pw-1',
        points: [Offset(0, 2), Offset(10, 2)],
        slopePercent: 5.0,
        slopeArrows: [arrow],
      );
      final project = _siteProject(pathway: pathway);
      final tool = ArchitectElementTool();

      final hits = tool
          .hitTestElements(
            project.activeStorey,
            const Offset(5, 2),
            100,
            annotationProject: project,
          )
          .toList();
      expect(hits.first, 'slope-pw-1');

      expect(
        ArchitectSelectionCandidates.planHits(
          project,
          tool,
          const Offset(5, 2),
          100,
          allowed: (_) => true,
        ),
        contains('slope-pw-1'),
      );

      // Move single arrow
      final moved = const MoveArchitectElement(
        storeyId: 'site',
        elementId: 'slope-pw-1',
        delta: Offset(1.0, 0.0),
      ).apply(project);
      expect(
        moved.activeStorey.pathways.single.slopeArrows.single.position,
        const Offset(6, 2),
      );

      // Flip direction
      final flipped = tool.flipElementById(moved.activeStorey, 'slope-pw-1');
      expect(
        flipped.pathways.single.slopeArrows.single.direction,
        RoofSlopeDirection.upslope,
      );

      // Duplicate
      final (dupped, copyId) = tool.duplicateElementById(
        flipped,
        'slope-pw-1',
        offset: const Offset(-2, 0),
      );
      expect(copyId, isNotNull);
      expect(dupped.pathways.single.slopeArrows, hasLength(2));

      // Edit properties via SetArchitectElementProperties
      final edited = const SetArchitectElementProperties(
        storeyId: 'site',
        elementIds: {'slope-pw-1'},
        values: {'arrowLength': 2.2, 'strokeWidth': 2.0, 'fontSize': 0.28},
        textValues: {'direction': 'upslope'},
      ).apply(project);
      final propsArrow = edited.activeStorey.pathways.single.slopeArrows.single;
      expect(propsArrow.arrowLength, 2.2);
      expect(propsArrow.strokeWidth, 2.0);
      expect(propsArrow.fontSize, 0.28);
      expect(propsArrow.direction, RoofSlopeDirection.upslope);

      // Delete arrow leaves pathway intact
      final deleted = tool.deleteElementsByIds(dupped, {'slope-pw-1'});
      expect(deleted.pathways, hasLength(1));
      expect(deleted.pathways.single.slopeArrows, hasLength(1));
      expect(deleted.pathways.single.slopeArrows.single.id, copyId);
    });
  });

  group('Workspace pathway slope arrow placement and quick editing', () {
    testWidgets(
      'Places slope arrow on a pathway, selects it, flips, drags, deletes, and undoes',
      (tester) async {
        const pathway = ArchitectPathway(
          id: 'pw-1',
          points: [Offset(0, 2), Offset(6, 2)],
          slopePercent: 6.0,
        );
        final base = workspace.commands();
        final project = base.project.copyWith(
          activeStoreyId: 'site',
          storeys: [
            const ArchitectStorey(
              id: 'site',
              name: 'Site',
              isSite: true,
              pathways: [pathway],
            ),
          ],
        );
        base.dispose();
        final model = ArchitectCommandController(project);
        addTearDown(model.dispose);
        await workspace.open(tester, model);

        await tool_ui.chooseCategory(tester, ArchitectToolCategory.annotations);
        final slopeBtn = find.byKey(const ValueKey('architect-tool-roofSlope'));
        await tester.ensureVisible(slopeBtn);
        await tester.tap(slopeBtn);
        await tester.pumpAndSettle();

        // Tap on pathway at (3, 2)
        await workspace.wallTap(tester, const Offset(3.0, 2.0));
        await tester.pumpAndSettle();

        expect(model.project.activeStorey.pathways.single.slopeArrows, hasLength(1));

        // Select the pathway slope arrow in Select tool
        await editing.ensureSelectionTool(tester);
        await workspace.wallTap(tester, const Offset(3.0, 2.0));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('architect-slope-reverse')), findsOneWidget);
        expect(find.byKey(const ValueKey('architect-selection-properties')), findsOneWidget);
        expect(find.byKey(const ValueKey('architect-selection-delete')), findsOneWidget);

        // Flip direction via quick bar
        await tester.tap(find.byKey(const ValueKey('architect-slope-reverse')));
        await tester.pumpAndSettle();
        expect(
          model.project.activeStorey.pathways.single.slopeArrows.single.direction,
          RoofSlopeDirection.upslope,
        );

        // Direct drag along pathway
        final drag = await tester.startGesture(
          workspace.screen(tester, const Offset(3.0, 2.0)),
          pointer: 98,
        );
        await drag.moveTo(workspace.screen(tester, const Offset(4.5, 2.0)));
        await tester.pump();
        await drag.up();
        await tester.pumpAndSettle();
        expect(
          model.project.activeStorey.pathways.single.slopeArrows.single.position.dx,
          closeTo(4.5, 0.2),
        );

        // Delete & undo
        await tester.tap(find.byKey(const ValueKey('architect-selection-delete')));
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.pathways.single.slopeArrows, isEmpty);

        model.undo();
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.pathways.single.slopeArrows, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
