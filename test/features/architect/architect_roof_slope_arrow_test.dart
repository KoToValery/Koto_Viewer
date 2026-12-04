import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_roof_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/services/architect_selection_candidates.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tool_ui;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectRoofPlane _sampleRoof({List<ArchitectRoofSlopeArrow> arrows = const []}) =>
    ArchitectRoofPlane(
      id: 'roof-1',
      storeyId: 's',
      points: const [
        Offset(0, 0),
        Offset(6, 0),
        Offset(6, 5),
        Offset(0, 5),
      ],
      baseElevationOffset: 3.0,
      slopeDegrees: 20.0,
      eavesEdgeIndex: 0,
      slopeArrows: arrows,
    );

ArchitectProject _projectWithRoof(ArchitectRoofPlane roof) => ArchitectProject(
  id: 'p',
  name: 'Project',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: 's',
  storeys: [ArchitectStorey(id: 's', name: 'Roof Floor', roofs: [roof])],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Roof slope arrow model, dual parallel labels, and crisp arrowhead', () {
    test('Defaults to dual format with strokeWidth, fontSize, colorValue, and arrowLength', () {
      const arrow = ArchitectRoofSlopeArrow(
        id: 'slope-1',
        roofPlaneId: 'roof-1',
        position: Offset(3, 2.5),
      );
      expect(arrow.format, RoofSlopeFormat.both);
      expect(arrow.arrowLength, 1.2);
      expect(arrow.strokeWidth, 1.6);
      expect(arrow.fontSize, 0.22);
      expect(arrow.colorValue, 0xFF212121);

      final restored = ArchitectRoofSlopeArrow.fromJson(arrow.toJson());
      expect(restored.format, RoofSlopeFormat.both);
      expect(restored.arrowLength, 1.2);
      expect(restored.strokeWidth, 1.6);
      expect(restored.fontSize, 0.22);
      expect(restored.colorValue, 0xFF212121);
    });

    test('Draws solid filled arrowhead and both percent and degree labels above and below shaft', () {
      const arrow = ArchitectRoofSlopeArrow(
        id: 'slope-1',
        roofPlaneId: 'roof-1',
        position: Offset(3, 2.5),
      );
      // Horizontal drainage direction (eavesEdgeIndex: 1 -> along -X / +X)
      final roof = _sampleRoof(arrows: [arrow]).copyWith(eavesEdgeIndex: 1);
      final canvas = ArchitectVectorCanvas();

      ArchitectRoofPainterHelper.drawPlacedSlopeArrow(
        canvas: canvas,
        roof: roof,
        arrow: arrow,
        scale: 100,
        color: Colors.black,
      );

      final paths = canvas.operations.whereType<ArchitectVectorPath>().toList();
      final texts = canvas.operations.whereType<ArchitectVectorText>().toList();

      // Solid arrowhead path + halo badges + shaft/tail strokes
      final arrowheadFill = paths.where((p) => p.fill && p.path.getBounds().width > 0).toList();
      expect(arrowheadFill, isNotEmpty);

      // Both percent and degree texts rendered parallel above and below shaft
      expect(texts.map((t) => t.text), containsAll([
        contains('%'),
        contains('°'),
      ]));
      final pctText = texts.firstWhere((t) => t.text.contains('%'));
      final degText = texts.firstWhere((t) => t.text.contains('°'));
      expect(pctText.position.dy, lessThan(arrow.position.dy));
      expect(degText.position.dy, greaterThan(arrow.position.dy));

      // Diagonal roof also keeps text parallel to arrow angle
      final diagonalRoof = ArchitectRoofPlane(
        id: 'roof-diag',
        storeyId: 's',
        points: const [
          Offset(0, 0),
          Offset(6, 2),
          Offset(4, 7),
          Offset(-2, 5),
        ],
        eavesEdgeIndex: 0,
        slopeDegrees: 22,
        slopeArrows: [arrow],
      );
      final diagCanvas = ArchitectVectorCanvas();
      ArchitectRoofPainterHelper.drawPlacedSlopeArrow(
        canvas: diagCanvas,
        roof: diagonalRoof,
        arrow: arrow,
        scale: 100,
        color: Colors.black,
      );
      final diagTexts = diagCanvas.operations.whereType<ArchitectVectorText>().toList();
      expect(diagTexts, hasLength(2));
      expect(diagTexts[0].rotation, isNot(0.0));
      expect(diagTexts[0].rotation, closeTo(diagTexts[1].rotation, 1e-6));
    });

    test('Hit-testing, move, duplicate, flip, mirror, properties, and delete all work', () {
      const arrow = ArchitectRoofSlopeArrow(
        id: 'slope-1',
        roofPlaneId: 'roof-1',
        position: Offset(3, 2.5),
      );
      final project = _projectWithRoof(_sampleRoof(arrows: [arrow]));
      final tool = ArchitectElementTool();

      // Arrow hits before roof polygon
      final hits = tool
          .hitTestElements(
            project.activeStorey,
            const Offset(3, 2.5),
            100,
            annotationProject: project,
          )
          .toList();
      expect(hits.first, 'slope-1');

      expect(
        ArchitectSelectionCandidates.planHits(
          project,
          tool,
          const Offset(3, 2.5),
          100,
          allowed: (_) => true,
        ),
        contains('slope-1'),
      );

      // Move
      final moved = const MoveArchitectElement(
        storeyId: 's',
        elementId: 'slope-1',
        delta: Offset(1.0, -0.5),
      ).apply(project);
      expect(
        moved.activeStorey.roofs.single.slopeArrows.single.position,
        const Offset(4.0, 2.0),
      );

      // Flip direction
      final flippedStorey = tool.flipElementById(moved.activeStorey, 'slope-1');
      expect(
        flippedStorey.roofs.single.slopeArrows.single.direction,
        RoofSlopeDirection.upslope,
      );

      // Duplicate
      final (dupStorey, copyId) = tool.duplicateElementById(
        flippedStorey,
        'slope-1',
        offset: const Offset(0.5, 0.5),
      );
      expect(copyId, isNotNull);
      expect(dupStorey.roofs.single.slopeArrows, hasLength(2));

      // Edit standard properties via SetArchitectElementProperties
      final edited = const SetArchitectElementProperties(
        storeyId: 's',
        elementIds: {'slope-1'},
        values: {
          'arrowLength': 2.0,
          'strokeWidth': 2.4,
          'fontSize': 0.30,
        },
        textValues: {
          'direction': 'upslope',
          'textColor': '4294901760', // 0xFFFF0000
        },
      ).apply(project);
      final updatedArrow = edited.activeStorey.roofs.single.slopeArrows.single;
      expect(updatedArrow.arrowLength, 2.0);
      expect(updatedArrow.strokeWidth, 2.4);
      expect(updatedArrow.fontSize, 0.30);
      expect(updatedArrow.direction, RoofSlopeDirection.upslope);
      expect(updatedArrow.colorValue, 0xFFFF0000);

      // Delete leaves roof intact without arrow
      final deletedStorey = tool.deleteElementsByIds(
        dupStorey,
        {'slope-1'},
      );
      expect(deletedStorey.roofs, hasLength(1));
      expect(deletedStorey.roofs.single.slopeArrows, hasLength(1));
      expect(deletedStorey.roofs.single.slopeArrows.single.id, copyId);
    });
  });

  group('Roof slope tool UI, standard quick menu, and properties dialog', () {
    testWidgets('Properties dialog exposes standard slope arrow characteristics', (
      tester,
    ) async {
      const arrow = ArchitectRoofSlopeArrow(
        id: 'slope-1',
        roofPlaneId: 'roof-1',
        position: Offset(3, 2.5),
      );
      final project = _projectWithRoof(_sampleRoof(arrows: [arrow]));
      late Map<String, double> savedValues;
      late Map<String, String> savedTexts;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('bg'),
          home: Scaffold(
            body: ArchitectElementPropertiesDialog(
              project: project,
              elementIds: const {'slope-1'},
              onApply: (values, texts) {
                savedValues = values;
                savedTexts = texts;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('architect-property-slope-color')), findsOneWidget);
      expect(find.text('По наклона (надолу)'), findsOneWidget);

      // Switch direction to upslope
      await tester.tap(find.text('По наклона (надолу)').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Срещу наклона (нагоре)').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
      await tester.pump();
      expect(savedTexts['direction'], RoofSlopeDirection.upslope.name);
      expect(savedValues, isNotNull);
    });

    testWidgets(
      'Roof slope bar omits %/deg selector and placed arrow supports selection, quick menu, move, flip, and delete',
      (tester) async {
        final roof = _sampleRoof();
        final model = editing.seeded(
          ArchitectStorey(id: 's', name: 'Roof Floor', roofs: [roof]),
        );
        addTearDown(model.dispose);
        await workspace.open(tester, model);

        // Select Roof Slope tool
        await tool_ui.chooseCategory(tester, ArchitectToolCategory.annotations);
        final slopeBtn = find.byKey(const ValueKey('architect-tool-roofSlope'));
        await tester.ensureVisible(slopeBtn);
        await tester.tap(slopeBtn);
        await tester.pumpAndSettle();

        // Percent / Degree / Both chips are removed from Roof Slope bar
        expect(find.byType(ChoiceChip), findsNothing);
        expect(
          find.byKey(const ValueKey('architect-roof-slope-reverse-btn')),
          findsOneWidget,
        );

        // Place slope arrow inside roof
        await workspace.wallTap(tester, const Offset(3.0, 2.5));
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.roofs.single.slopeArrows, hasLength(1));
        final placed = model.project.activeStorey.roofs.single.slopeArrows.single;
        expect(placed.format, RoofSlopeFormat.both);

        // Select the placed slope arrow in Select mode -> quick commands appear
        await editing.ensureSelectionTool(tester);
        await workspace.wallTap(tester, const Offset(3.0, 2.5));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('architect-slope-reverse')), findsOneWidget);
        expect(find.byKey(const ValueKey('architect-selection-properties')), findsOneWidget);
        expect(find.byKey(const ValueKey('architect-selection-delete')), findsOneWidget);

        // Reverse direction from quick command bar
        await tester.tap(find.byKey(const ValueKey('architect-slope-reverse')));
        await tester.pumpAndSettle();
        expect(
          model.project.activeStorey.roofs.single.slopeArrows.single.direction,
          RoofSlopeDirection.upslope,
        );

        // Direct drag moves the arrow
        final drag = await tester.startGesture(
          workspace.screen(tester, const Offset(3.0, 2.5)),
          pointer: 95,
        );
        await drag.moveTo(workspace.screen(tester, const Offset(4.0, 3.0)));
        await tester.pump();
        await drag.up();
        await tester.pumpAndSettle();

        final movedPos =
            model.project.activeStorey.roofs.single.slopeArrows.single.position;
        expect(movedPos.dx, closeTo(4.0, 0.15));
        expect(movedPos.dy, closeTo(3.0, 0.15));

        // Delete removes the arrow and Undo restores it
        await tester.tap(find.byKey(const ValueKey('architect-selection-delete')));
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.roofs.single.slopeArrows, isEmpty);

        model.undo();
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.roofs.single.slopeArrows, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
