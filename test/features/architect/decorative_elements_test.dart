import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/features/architect/models/architect_elevation.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_offset_grip.dart';
import 'package:kotoview/src/features/architect/services/architect_building_elevation.dart';
import 'package:kotoview/src/features/architect/services/architect_building_section.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_decorative_geometry.dart';
import 'package:kotoview/src/features/architect/services/architect_projection_editing.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/widgets/architect_decorative_drafting_overlay.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_editor.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'architect_projection_test_helper.dart' as projection;
import 'architect_tool_test_helper.dart' as tools;
import 'architect_workspace_interaction_test.dart' as workspace;
import 'architect_workspace_views_test.dart' as views;

void main() {
  ArchitectProject sampleProject() {
    final wall = ArchitectWall(
      id: 'wall_1',
      startPoint: const Offset(0, 0),
      endPoint: const Offset(6, 0),
      thickness: 0.30,
      height: 3.00,
    );
    final storey = ArchitectStorey(
      id: 'storey_1',
      name: 'Ground Floor',
      elevation: 0.0,
      height: 3.00,
      walls: [wall],
    );
    final now = DateTime(2026, 1, 1);
    return ArchitectProject(
      id: 'proj_decor',
      name: 'Decorative Test Project',
      createdAt: now,
      updatedAt: now,
      storeys: [storey],
      activeStoreyId: 'storey_1',
      sections: const [
        ArchitectSection(
          id: 'sec_1',
          name: 'A-A',
          start: Offset(3, -2),
          end: Offset(3, 2),
        ),
      ],
      elevations: const [
        ArchitectElevation(
          id: 'elev_1',
          start: Offset(0, -3),
          end: Offset(6, -3),
        ),
      ],
    );
  }

  group('3D Decorative Elements Model & Geometry', () {
    test('an unhosted facade profile remains visible and selectable', () {
      final sample = sampleProject();
      var project = sample.copyWith(
        storeys: [sample.activeStorey.copyWith(walls: [])],
      );
      final view = project.elevations.single;
      final created = ArchitectDecorativeGeometry.createFromElevation(
        id: 'unhosted',
        project: project,
        view: view,
        viewContour: const [
          Offset(-1, 1),
          Offset(1, 1),
          Offset(1, 2),
          Offset(-1, 2),
        ],
        normalOffset: .2,
      );
      project = CreateArchitectDecorativeElement(
        storeyId: created.storeyId,
        element: created.element,
      ).apply(project);
      final facade = ArchitectBuildingElevation.build(project, view);
      expect(
        ArchitectProjectionEditing.pick(
          project,
          facade.elementPaths,
          const Offset(0, 1.5),
          0.01,
        ),
        'unhosted',
      );
    });

    testWidgets(
      'facade profile hands off touch drafting to selection and commands',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final model = ArchitectCommandController(sampleProject());
        addTearDown(model.dispose);
        await workspace.open(tester, model);
        await views.select(tester, 'elevation', 'elev_1');
        await tools.chooseCategory(tester, ArchitectToolCategory.decorative);
        await tester.tap(
          find.byKey(const ValueKey('architect-tool-decorativeProfile')),
        );
        await projection.settleProjection(tester);

        final draft = find.byType(ArchitectDecorativeDraftingOverlay);
        final overlay = tester.widget<ArchitectDecorativeDraftingOverlay>(
          draft,
        );
        Offset draftScreen(Offset p) =>
            tester.getTopLeft(draft) + overlay.toScreen(p);
        final initial = draftScreen(const Offset(-1.5, .8));
        await tester.tapAt(initial);
        await tester.pump();
        await tester.dragFrom(
          initial + ArchitectOffsetGrip.diagonal(overlay.handleLength),
          draftScreen(const Offset(-1, .8)) - initial,
        );
        await tester.pump();
        final placePoint = find.byKey(const ValueKey('decorative-draft-point'));
        await tester.tap(placePoint);
        await tester.pump();
        for (final point in const [
          Offset(1, .8),
          Offset(1, 2.2),
          Offset(-1, 2.2),
        ]) {
          await tester.tapAt(draftScreen(point));
          await tester.pump();
          await tester.tap(placePoint);
          await tester.pump();
        }
        await tester.tap(find.byKey(const ValueKey('decorative-draft-finish')));
        await projection.settleProjection(tester);
        expect(draft, findsNothing);
        final decor = model.project.activeStorey.decorativeElements.single;
        expect(model.undoCount, 1);
        final editor = find.byType(ArchitectProjectionEditor);
        expect(editor, findsOneWidget);
        Future<ArchitectProjectionEditor> currentProjection() async {
          for (var attempt = 0; attempt < 100; attempt++) {
            final current = tester.widget<ArchitectProjectionEditor>(editor);
            if (!current.geometryLoading) return current;
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump();
          }
          throw TestFailure('The facade geometry did not finish loading');
        }

        final widget = await currentProjection();
        expect(widget.initialSelection, decor.id);
        expect(
          widget.paths,
          contains(decor.id),
          reason:
              'Geometry loading: ${widget.geometryLoading}, profile: ${decor.toJson()}',
        );
        final properties = find.byKey(const ValueKey('projection-properties'));
        expect(properties, findsOneWidget);
        expect(decor.spanLength, closeTo(2, .02));
        await tester.tap(properties);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('studio-width-chip')), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        final bounds = widget.paths[decor.id]!.getBounds();
        final right = Offset(bounds.right, bounds.center.dy);
        final stretch =
            widget.toScreen(right + const Offset(.4, 0)) -
            widget.toScreen(right);
        await tester.dragFrom(
          tester.getTopLeft(editor) +
              widget.toScreen(right) +
              ArchitectOffsetGrip.diagonal(widget.handleLength),
          stretch,
        );
        await projection.settleProjection(tester);
        expect(
          model.project.activeStorey.decorativeElements.single.spanLength,
          closeTo(2.4, .02),
        );
        expect(model.undoCount, 2);

        final updated = await currentProjection();
        expect(properties, findsOneWidget);
        final body = updated.paths[decor.id]!.getBounds().center;
        await tester.tapAt(
          tester.getTopLeft(editor) + updated.toScreen(body),
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        expect(find.text('Duplicate'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await projection.settleProjection(tester);
        expect(model.project.activeStorey.decorativeElements, isEmpty);
        expect(model.undoCount, 3);
        model.undo();
        await projection.settleProjection(tester);
        expect(
          model.project.activeStorey.decorativeElements.single.id,
          decor.id,
        );
        expect(tester.takeException(), isNull);
      },
    );

    test('Preset catalog and JSON round-trip preserve all properties', () {
      final catalog = ArchitectDecorativeElement.standardCatalog();
      expect(catalog.length, greaterThanOrEqualTo(7));

      for (final preset in catalog) {
        final json = preset.toJson();
        final restored = ArchitectDecorativeElement.fromJson(json);
        expect(restored.id, preset.id);
        expect(restored.spanLength, closeTo(preset.spanLength, 1e-6));
        expect(restored.height, closeTo(preset.height, 1e-6));
        expect(restored.depth, closeTo(preset.depth, 1e-6));
        expect(restored.material, preset.material);

        final mesh = ArchitectDecorativeGeometry.buildLocalMesh(restored);
        expect(mesh, isNotEmpty);
      }
    });

    test(
      'In-Context Facade Drafting snaps to wall and creates 5cm 3D element',
      () {
        var project = sampleProject();
        final elev = project.elevations.first;

        final created = ArchitectDecorativeGeometry.createFromElevation(
          id: 'decor_frame_1',
          project: project,
          view: elev,
          viewContour: const [
            Offset(-0.6, 1.0),
            Offset(0.6, 1.0),
            Offset(0.6, 2.2),
            Offset(-0.6, 2.2),
          ],
          depth: 0.05,
          frameWidth: 0.12,
          material: ArchitectDecorativeMaterial.eps,
        );

        expect(created.storeyId, 'storey_1');
        expect(created.element.hostWallId, 'wall_1');
        expect(created.element.depth, closeTo(0.05, 1e-6));
        expect(created.element.spanLength, closeTo(1.20, 1e-6));
        expect(created.element.height, closeTo(1.20, 1e-6));
        expect(created.element.frameWidth, closeTo(0.12, 1e-6));
        expect(created.element.showOnPlan, isFalse);

        project = CreateArchitectDecorativeElement(
          storeyId: created.storeyId,
          element: created.element,
        ).apply(project);

        expect(project.activeStorey.decorativeElements.length, 1);

        // Verify projection in Facade (Elevation)
        final facadeDrawing = ArchitectBuildingElevation.build(project, elev);
        expect(facadeDrawing.elementPaths.containsKey('decor_frame_1'), isTrue);

        // Verify stretching left/right on the Facade
        final stretched = ArchitectProjectionEditing.stretchDecorative(
          project,
          'decor_frame_1',
          0.40,
          elev.right,
          isLeft: false,
        );
        final updatedDecor = stretched.activeStorey.decorativeElements.single;
        expect(updatedDecor.spanLength, closeTo(1.60, 1e-6));

        // Verify clearance measures (Left, Right, Sill, Head)
        final measures = ArchitectProjectionEditing.measures(
          stretched,
          'decor_frame_1',
          elev.centre,
          elev.right,
        );
        expect(measures.length, 4);
      },
    );

    test(
      'In-Context Section Drafting extrudes along wall and slices in section',
      () {
        var project = sampleProject();
        final sec = project.sections.first;

        final created = ArchitectDecorativeGeometry.createFromSection(
          id: 'decor_cornice_1',
          project: project,
          cut: sec,
          sectionProfile: const [
            Offset(1.65, 2.75),
            Offset(1.85, 2.75),
            Offset(1.85, 3.00),
            Offset(1.65, 3.00),
          ],
          spanLength: 2.50,
          material: ArchitectDecorativeMaterial.stone,
        );

        expect(created.element.spanLength, closeTo(2.50, 1e-6));
        expect(created.element.depth, closeTo(0.20, 1e-6));
        expect(created.element.height, closeTo(0.25, 1e-6));

        project = CreateArchitectDecorativeElement(
          storeyId: created.storeyId,
          element: created.element,
        ).apply(project);

        final sectionGeom = ArchitectBuildingSection.build(project, sec);
        expect(sectionGeom.elementPaths.containsKey('decor_cornice_1'), isTrue);
        expect(
          sectionGeom.regions.any((r) => r.sourceId == 'decor_cornice_1'),
          isTrue,
        );
      },
    );

    test(
      '2-Axis 3D Boolean Intersection builds solid from custom front + side profiles',
      () {
        final bracket = ArchitectDecorativeElement.standardCatalog().firstWhere(
          (e) => e.id == 'preset_bracket',
        );
        // Customize front contour into a tapered keystone/arch shape as well
        final dualSculpted = bracket.copyWith(
          frontPolygon: const [
            Offset(0.03, 0.0),
            Offset(0.11, 0.0),
            Offset(0.14, 0.36),
            Offset(0.0, 0.36),
          ],
        );
        final mesh = ArchitectDecorativeGeometry.buildLocalMesh(dualSculpted);
        expect(mesh, isNotEmpty);
      },
    );

    test('Plan visibility defaults to false and toggles via command', () {
      var project = sampleProject();
      expect(project.showDecorativeOnPlan, isFalse);

      final preset = ArchitectDecorativeElement.standardCatalog().first;
      project = CreateArchitectDecorativeElement(
        storeyId: 'storey_1',
        element: preset.copyWith(id: 'decor_1'),
      ).apply(project);

      expect(
        ArchitectSelection.outline(project, 'decor_1').getBounds().isEmpty,
        isFalse,
      );

      project = const SetArchitectShowDecorativeOnPlan(true).apply(project);
      expect(project.showDecorativeOnPlan, isTrue);
    });
  });
}
