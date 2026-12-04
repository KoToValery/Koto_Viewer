import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_annotation_layout.dart';
import 'package:kotoview/src/features/architect/rendering/architect_elements_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_selection_candidates.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tool_ui;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectProject _projectWith(ArchitectStorey storey) => ArchitectProject(
  id: 'p',
  name: 'Project',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: storey.id,
  storeys: [storey],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Leader annotation defaults and solid cap geometry', () {
    test('Leader annotations default bordered=true while plain text defaults false', () {
      const plain = ArchitectAnnotation(
        id: 't1',
        position: Offset.zero,
        text: 'Plain',
      );
      const leader = ArchitectAnnotation(
        id: 'l1',
        position: Offset(2, 1),
        text: 'Callout',
        hasLeader: true,
        leaderArrowPoint: Offset(0, 0),
        leaderLandingPoint: Offset(1.5, 1),
      );
      expect(plain.bordered, isFalse);
      expect(leader.bordered, isTrue);

      // Legacy JSON without bordered flag defaults leader=true, plain=false
      final legacyLeader = ArchitectAnnotation.fromJson({
        'id': 'l2',
        'position': {'x': 2.0, 'y': 1.0},
        'text': 'Legacy',
        'hasLeader': true,
        'leaderArrowPoint': {'x': 0.0, 'y': 0.0},
      });
      expect(legacyLeader.bordered, isTrue);

      // Explicitly disabled border persists through JSON round-trip
      final unborderedLeader = leader.copyWith(bordered: false);
      final restored = ArchitectAnnotation.fromJson(unborderedLeader.toJson());
      expect(restored.bordered, isFalse);
    });

    test('Draws visible solid dot/arrow tip, shoulder, and border', () {
      for (final cap in [
        ArchitectLineEndCap.arrowFilled,
        ArchitectLineEndCap.dotFilled,
      ]) {
        final ann = ArchitectAnnotation(
          id: 'l1',
          position: const Offset(3, 1),
          text: 'Beam 25/40',
          hasLeader: true,
          leaderArrowPoint: const Offset(0, 0),
          leaderLandingPoint: const Offset(2.2, 1),
          leaderArrowStyle: cap,
          leaderArrowSize: 0.18, // Even small legacy size remains clearly visible
        );
        final storey = ArchitectStorey(
          id: 's',
          name: 'Floor',
          annotations: [ann],
        );
        final project = _projectWith(storey);
        final canvas = ArchitectVectorCanvas();
        const zoomScale = 100.0;
        ArchitectTextScope(project.document, 'plan:s', 100, zoomScale).run(
          () => ArchitectElementsPainterHelper.drawAnnotations(
            canvas: canvas,
            storey: storey,
            zoomScale: zoomScale,
          ),
        );

        final filledOps = canvas.operations
            .whereType<ArchitectVectorPath>()
            .where((op) => op.fill)
            .toList();
        expect(filledOps, isNotEmpty);

        // Filled tip sits at arrowPoint with visible screen size (>= 6 px across)
        final tipOp = filledOps.first;
        final bounds = tipOp.bounds;
        expect(bounds.contains(ann.leaderArrowPoint!), isTrue);
        expect(math.max(bounds.width, bounds.height) * zoomScale, greaterThanOrEqualTo(6.0));
      }
    });

    test('Leader shoulder flips cleanly when text moves across arrowPoint', () {
      const rightSide = ArchitectAnnotation(
        id: 'l1',
        position: Offset(4, 2),
        text: 'Note',
        hasLeader: true,
        leaderArrowPoint: Offset(1, 2),
      );
      final rightGeom = ArchitectAnnotationLayout.leaderGeometry(rightSide)!;
      expect(rightGeom.landingPoint.dx, lessThan(rightGeom.attachPoint.dx));
      expect(rightGeom.attachPoint.dx, greaterThan(rightGeom.arrowPoint.dx));

      final leftSide = rightSide.copyWith(position: const Offset(-3, 2));
      final leftGeom = ArchitectAnnotationLayout.leaderGeometry(leftSide)!;
      expect(leftGeom.landingPoint.dx, greaterThan(leftGeom.attachPoint.dx));
      expect(leftGeom.attachPoint.dx, lessThan(leftGeom.arrowPoint.dx));
    });

    test('Hit testing separates text box from leader line and translates whole assembly via MoveArchitectElement', () {
      const draft = ArchitectAnnotation(
        id: 'l1',
        position: Offset(3, 1),
        text: 'Column C1',
        hasLeader: true,
        leaderArrowPoint: Offset(0, 0),
        leaderLandingPoint: Offset(2.5, 1),
      );
      final placed = draft.copyWith(
        position: ArchitectAnnotationLayout.positionForLeaderPlacement(
          draft,
          arrowPoint: const Offset(0, 0),
          landingPoint: const Offset(2.5, 1),
        ),
      );
      final project = _projectWith(
        ArchitectStorey(id: 's', name: 'Floor', annotations: [placed]),
      );
      final geom = ArchitectAnnotationLayout.leaderGeometry(
        placed,
        project: project,
        renderScale: 100,
      )!;
      final textBounds = ArchitectAnnotationLayout.outline(
        placed,
        project: project,
        renderScale: 100,
      ).getBounds();

      // Hitting text center returns .text
      final textCenter = Offset(
        (geom.attachPoint.dx + textBounds.right) / 2,
        geom.attachPoint.dy,
      );
      expect(
        ArchitectAnnotationLayout.hitTestLeader(
          placed,
          textCenter,
          project: project,
          renderScale: 100,
          textTolerance: 4 / 100,
          lineTolerance: 10 / 100,
        ),
        ArchitectLeaderHitPart.text,
      );

      // Hitting leader midpoint returns .leaderLine
      final leaderMid = Offset.lerp(geom.arrowPoint, geom.landingPoint, 0.5)!;
      expect(
        ArchitectAnnotationLayout.hitTestLeader(
          placed,
          leaderMid,
          project: project,
          renderScale: 100,
          textTolerance: 4 / 100,
          lineTolerance: 10 / 100,
        ),
        ArchitectLeaderHitPart.leaderLine,
      );

      // Both tool hit-test and planHits detect leader line hits
      final tool = ArchitectElementTool();
      expect(
        tool
            .hitTestElements(
              project.activeStorey,
              leaderMid,
              100,
              annotationProject: project,
            )
            .toList(),
        contains('l1'),
      );
      expect(
        ArchitectSelectionCandidates.planHits(
          project,
          tool,
          leaderMid,
          100,
          allowed: (_) => true,
        ),
        contains('l1'),
      );

      // MoveArchitectElement translates text + landing + arrowPoint together
      final moved = const MoveArchitectElement(
        storeyId: 's',
        elementId: 'l1',
        delta: Offset(1.5, -0.5),
      ).apply(project);
      final movedAnn = moved.activeStorey.annotations.single;
      expect(movedAnn.position, placed.position + const Offset(1.5, -0.5));
      expect(movedAnn.leaderArrowPoint, const Offset(1.5, -0.5));
      expect(movedAnn.leaderLandingPoint, const Offset(4.0, 0.5));
    });
  });

  group('Leader creation and two-mode normal drag in workspace', () {
    testWidgets('Properties dialog lets user switch leader dot vs arrow style', (
      tester,
    ) async {
      const leader = ArchitectAnnotation(
        id: 'l1',
        position: Offset(2, 1),
        text: 'Note',
        hasLeader: true,
        leaderArrowPoint: Offset(0, 0),
        leaderLandingPoint: Offset(1.5, 1),
      );
      final project = _projectWith(
        const ArchitectStorey(id: 's', name: 'Floor', annotations: [leader]),
      );
      late Map<String, String> savedTexts;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('bg'),
          home: Scaffold(
            body: ArchitectElementPropertiesDialog(
              project: project,
              elementIds: const {'l1'},
              onApply: (_, texts) {
                savedTexts = texts;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final arrowDropdown = find.text('Плътна стрелка').first;
      expect(find.byKey(const ValueKey('architect-property-text-border')), findsOneWidget);
      // Scroll dropdown into view and pick Filled Dot
      await tester.ensureVisible(arrowDropdown);
      await tester.pumpAndSettle();
      await tester.tap(arrowDropdown);
      await tester.pumpAndSettle();
      final dotLabel = find.text('Плътна точка');
      await tester.tap(dotLabel.last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
      await tester.pump();
      expect(savedTexts['leaderArrowStyle'], ArchitectLineEndCap.dotFilled.name);
    });

    testWidgets(
      'Leader defaults bordered=true and supports dragging text alone or dragging line with text',
      (tester) async {
        final model = editing.seeded(
          const ArchitectStorey(id: 's', name: 'Floor'),
        );
        addTearDown(model.dispose);
        await workspace.open(tester, model);

        await tool_ui.chooseCategory(tester, ArchitectToolCategory.annotations);
        final leaderBtn = find.byKey(const ValueKey('architect-tool-leader'));
        await tester.ensureVisible(leaderBtn);
        await tester.tap(leaderBtn);
        await tester.pumpAndSettle();

        // Switch style to dotFilled on the leader bar before placing
        final dotChip = find.byKey(
          const ValueKey('architect-leader-style-dotFilled'),
        );
        expect(dotChip, findsOneWidget);
        await tester.tap(dotChip);
        await tester.pump();

        // Place arrow at (0, 0) and landing at (2, 1)
        await workspace.wallTap(tester, const Offset(0, 0));
        await workspace.wallTap(tester, const Offset(2, 1));
        await tester.pumpAndSettle();

        // Border toggle defaults ON
        final checkbox = tester.widget<CheckboxListTile>(
          find.byKey(const ValueKey('architect-leader-border-toggle')),
        );
        expect(checkbox.value, isTrue);

        await tester.enterText(find.byType(TextField), 'Callout 1');
        await tester.pump();
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();

        expect(model.project.activeStorey.annotations, hasLength(1));
        final created = model.project.activeStorey.annotations.single;
        expect(created.hasLeader, isTrue);
        expect(created.bordered, isTrue);
        expect(created.leaderArrowStyle, ArchitectLineEndCap.dotFilled);
        expect(created.leaderArrowPoint, const Offset(0, 0));
        expect(created.leaderArrowSize, greaterThanOrEqualTo(2.0));

        // Switch to Select tool and tap the leader line to select the annotation
        await editing.ensureSelectionTool(tester);

        final scale = workspace.camera(tester).scale;
        final initialGeom = ArchitectAnnotationLayout.leaderGeometry(
          created,
          project: model.project,
          renderScale: scale,
        )!;
        final leaderMid = Offset.lerp(
          initialGeom.arrowPoint,
          initialGeom.landingPoint,
          0.5,
        )!;
        await workspace.wallTap(tester, leaderMid);
        await tester.pumpAndSettle();

        // Mode 1: Grab the TEXT box -> text & landing move, arrowPoint stays fixed!
        final textBoxBounds = ArchitectAnnotationLayout.outline(
          created.copyWith(hasLeader: false),
          project: model.project,
          renderScale: scale,
        ).getBounds();
        final textCenter = textBoxBounds.center;
        final textDrag = await tester.startGesture(
          workspace.screen(tester, textCenter),
          pointer: 91,
        );
        await textDrag.moveTo(
          workspace.screen(tester, textCenter + const Offset(1.0, 0.5)),
        );
        await tester.pump();
        await textDrag.up();
        await tester.pumpAndSettle();

        final afterTextDrag = model.project.activeStorey.annotations.single;
        expect(
          (afterTextDrag.position.dx - created.position.dx),
          closeTo(1.0, 0.15),
        );
        expect(
          (afterTextDrag.position.dy - created.position.dy),
          closeTo(0.5, 0.15),
        );
        expect(afterTextDrag.leaderArrowPoint, const Offset(0, 0));
        expect(afterTextDrag.leaderLandingPoint, isNot(created.leaderLandingPoint));

        // Mode 2: Grab the LEADER LINE -> line AND text move together!
        final updatedGeom = ArchitectAnnotationLayout.leaderGeometry(
          afterTextDrag,
          project: model.project,
          renderScale: scale,
        )!;
        final updatedMid = Offset.lerp(
          updatedGeom.arrowPoint,
          updatedGeom.landingPoint,
          0.5,
        )!;
        final lineDrag = await tester.startGesture(
          workspace.screen(tester, updatedMid),
          pointer: 92,
        );
        await lineDrag.moveTo(
          workspace.screen(tester, updatedMid + const Offset(0.5, -1.0)),
        );
        await tester.pump();
        await lineDrag.up();
        await tester.pumpAndSettle();

        final afterLineDrag = model.project.activeStorey.annotations.single;
        expect(
          afterLineDrag.leaderArrowPoint!.dx,
          closeTo(0.5, 0.15),
        );
        expect(
          afterLineDrag.leaderArrowPoint!.dy,
          closeTo(-1.0, 0.15),
        );
        expect(
          afterLineDrag.position.dx - afterTextDrag.position.dx,
          closeTo(afterLineDrag.leaderArrowPoint!.dx, 0.05),
        );
        expect(
          afterLineDrag.position.dy - afterTextDrag.position.dy,
          closeTo(afterLineDrag.leaderArrowPoint!.dy, 0.05),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
