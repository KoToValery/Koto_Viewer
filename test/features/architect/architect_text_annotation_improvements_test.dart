import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_annotation_layout.dart';
import 'package:kotoview/src/features/architect/rendering/architect_elements_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/services/architect_selection_candidates.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';
import 'architect_editing_test.dart' as editing;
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

  group('ArchitectAnnotation border property', () {
    test('Serialization, copyWith, applyProperties, and vector rendering', () {
      const ann = ArchitectAnnotation(
        id: 't1',
        position: Offset(1, 2),
        text: 'Room Note',
        bordered: true,
      );
      expect(ann.bordered, isTrue);
      final json = ann.toJson();
      expect(json['bordered'], isTrue);
      final restored = ArchitectAnnotation.fromJson(json);
      expect(restored.bordered, isTrue);
      expect(restored.copyWith(bordered: false).bordered, isFalse);

      final storey = const ArchitectStorey(
        id: 's',
        name: 'Floor',
        annotations: [ann],
      );
      final project = _projectWith(storey);

      // Toggle bordered off and back on via SetArchitectElementProperties
      final unbordered = const SetArchitectElementProperties(
        storeyId: 's',
        elementIds: {'t1'},
        textValues: {'bordered': 'false'},
      ).apply(project);
      expect(unbordered.activeStorey.annotations.single.bordered, isFalse);

      final rebordered = const SetArchitectElementProperties(
        storeyId: 's',
        elementIds: {'t1'},
        textValues: {'bordered': 'true'},
      ).apply(unbordered);
      expect(rebordered.activeStorey.annotations.single.bordered, isTrue);

      // Render with border vs without border
      final borderedCanvas = ArchitectVectorCanvas();
      ArchitectTextScope(rebordered.document, 'plan:s', 100, 100).run(
        () => ArchitectElementsPainterHelper.drawAnnotations(
          canvas: borderedCanvas,
          storey: rebordered.activeStorey,
          zoomScale: 100,
        ),
      );
      final plainCanvas = ArchitectVectorCanvas();
      ArchitectTextScope(unbordered.document, 'plan:s', 100, 100).run(
        () => ArchitectElementsPainterHelper.drawAnnotations(
          canvas: plainCanvas,
          storey: unbordered.activeStorey,
          zoomScale: 100,
        ),
      );
      expect(
        borderedCanvas.operations.length,
        greaterThan(plainCanvas.operations.length),
      );
    });

    testWidgets('Properties dialog toggles border line property', (
      tester,
    ) async {
      const ann = ArchitectAnnotation(
        id: 't1',
        position: Offset(0, 0),
        text: 'Note',
      );
      final project = _projectWith(
        const ArchitectStorey(id: 's', name: 'Floor', annotations: [ann]),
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
              elementIds: const {'t1'},
              onApply: (_, texts) {
                savedTexts = texts;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final borderCheckbox = find.byKey(
        const ValueKey('architect-property-text-border'),
      );
      expect(borderCheckbox, findsOneWidget);
      await tester.ensureVisible(borderCheckbox);
      await tester.pumpAndSettle();
      await tester.tap(borderCheckbox);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
      await tester.pump();
      expect(savedTexts['bordered'], 'true');
    });
  });

  group('Text selection zone precision', () {
    test('Rotated and zoomed text uses tight rendered bounds instead of oversized box', () {
      const ann = ArchitectAnnotation(
        id: 't1',
        position: Offset(0, 0),
        text: 'AB',
        rotationDeg: 45,
      );
      final storey = const ArchitectStorey(
        id: 's',
        name: 'Floor',
        annotations: [ann],
      );
      final project = _projectWith(storey);
      const scale = 200.0;
      final tool = ArchitectElementTool();

      final outline = ArchitectAnnotationLayout.outline(
        ann,
        project: project,
        renderScale: scale,
      );
      final bounds = outline.getBounds();

      // Center of the rendered text is hit
      expect(
        tool
            .hitTestElements(
              storey,
              bounds.center,
              scale,
              annotationProject: project,
            )
            .toList(),
        contains('t1'),
      );

      // 10 px outside the visible box must NOT hit (previously 14-22px AABB inflation hit)
      final outsidePt = bounds.topRight + const Offset(10 / scale, -10 / scale);
      expect(
        tool
            .hitTestElements(
              storey,
              outsidePt,
              scale,
              annotationProject: project,
            )
            .toList(),
        isEmpty,
      );

      // planHits also excludes points outside tight margin
      expect(
        ArchitectSelectionCandidates.planHits(
          project,
          tool,
          outsidePt,
          scale,
          allowed: (_) => true,
        ),
        isEmpty,
      );
    });
  });

  group('Text input dialog readability and border toggle', () {
    testWidgets('Text creation dialog uses readable FilledButton and supports border toggle', (
      tester,
    ) async {
      final model = editing.seeded(
        const ArchitectStorey(id: 's', name: 'Floor'),
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await editing.selectTool(tester, 'text');
      await workspace.wallTap(tester, const Offset(1.0, 1.0));
      await tester.pumpAndSettle();

      // Dialog should use FilledButton (no white text on white ElevatedButton)
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);

      // TextField text color should NOT be forced white on a light surface
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.style?.color, isNot(Colors.white));

      // Toggle border line and save
      await tester.tap(
        find.byKey(const ValueKey('architect-annotation-border-toggle')),
      );
      await tester.pump();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(model.project.activeStorey.annotations, hasLength(1));
      expect(model.project.activeStorey.annotations.single.bordered, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
