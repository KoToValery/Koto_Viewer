import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_wall_arc_guide.dart';
import 'package:kotoview/src/features/architect/widgets/architect_curving_edge_overlay.dart';
import 'package:kotoview/src/features/architect/widgets/architect_wall_arc_dimension_dialog.dart';
import 'architect_arc_dimension_ui_test.dart' as arc_ui;
import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tools;
import 'architect_workspace_interaction_test.dart' as workspace;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Arc direction visual indicator and flip controls', () {
    test('ArchitectWallArcGuide renders both curved and flat directional arrows', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      // Curved case: apex distinct from chord midpoint
      ArchitectWallArcGuide.paint(
        canvas,
        p1: const Offset(0, 100),
        p2: const Offset(200, 100),
        chordMid: const Offset(100, 100),
        apex: const Offset(100, 40),
        isCurved: true,
      );
      // Flat case: falls back to grip direction arrow
      ArchitectWallArcGuide.paint(
        canvas,
        p1: const Offset(0, 200),
        p2: const Offset(200, 200),
        chordMid: const Offset(100, 200),
        apex: const Offset(100, 200),
        fallbackTarget: const Offset(100, 150),
        isCurved: false,
      );
      recorder.endRecording().dispose();
    });

    testWidgets(
      'ArchitectWallArcDimensionDialog flips direction for both straight and curved walls',
      (tester) async {
        final straight = editing.wall(
          'w1',
          const Offset(-2, 0),
          const Offset(2, 0),
        );
        final previews = <ArchitectWall>[];
        ArchitectWall? saved;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('bg'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ArchitectWallArcDimensionDialog(
                project: ArchitectProject(
                  id: 'p',
                  name: 'Test',
                  createdAt: DateTime(2026),
                  updatedAt: DateTime(2026),
                  activeStoreyId: 's',
                  storeys: [
                    ArchitectStorey(id: 's', name: '', walls: [straight]),
                  ],
                ),
                wall: straight,
                dimension: ArchitectArcDimension.sagitta,
                confirmLabel: 'Запази',
                onDimension: (_) {},
                onPreview: previews.add,
                validate: (w) => w.validateGeometry(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Обърни дъгата'), findsOneWidget);
        // Flip direction before entering value on straight wall -> negative sign
        await tester.tap(
          find.byKey(const ValueKey('wall-arc-flip-direction')),
        );
        await tester.pumpAndSettle();
        await arc_ui.enter(tester, '0.8');
        expect(previews.last.arcBulge, lessThan(0));
        expect(previews.last.arc!.sagitta, closeTo(0.8, 1e-8));

        // Flip again -> positive bulge with same sagitta
        await tester.tap(
          find.byKey(const ValueKey('wall-arc-flip-direction')),
        );
        await tester.pumpAndSettle();
        expect(previews.last.arcBulge, greaterThan(0));
        expect(previews.last.arc!.sagitta, closeTo(0.8, 1e-8));

        // Flip once more -> negative, then verify Navigator result via Builder dialog
        await tester.tap(
          find.byKey(const ValueKey('wall-arc-flip-direction')),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    saved = await showDialog<ArchitectWall>(
                      context: context,
                      builder: (_) => ArchitectWallArcDimensionDialog(
                        project: ArchitectProject(
                          id: 'p',
                          name: 'Test',
                          createdAt: DateTime(2026),
                          updatedAt: DateTime(2026),
                          activeStoreyId: 's',
                          storeys: [
                            ArchitectStorey(
                              id: 's',
                              name: '',
                              walls: [straight.copyWith(arcBulge: 0.4)],
                            ),
                          ],
                        ),
                        wall: straight.copyWith(arcBulge: 0.4),
                        dimension: ArchitectArcDimension.sagitta,
                        confirmLabel: 'Save',
                        onDimension: (_) {},
                        onPreview: (_) {},
                        validate: (w) => w.validateGeometry(),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('wall-arc-flip-direction')),
        );
        await tester.pumpAndSettle();
        await arc_ui.button(tester, 'wall-arc-dimension-save');
        expect(saved?.arcBulge, closeTo(-0.4, 1e-8));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'New curved wall draft shows flip button, reverses bulge, and commits reversed wall',
      (tester) async {
        final model = editing.seeded(const ArchitectStorey(id: 's', name: ''));
        addTearDown(model.dispose);
        await arc_ui.open(tester, model, 'en', const Size(390, 844));
        await editing.selectTool(tester, 'wall');
        await arc_ui.button(tester, 'wall-arc-toggle');
        await workspace.wallTap(tester, const Offset(-2, 0));
        await workspace.wallTap(tester, const Offset(2, 0));
        await arc_ui.button(tester, 'wall-end');

        final initialBulge = workspace.overlay(tester).activeWallArcBulge!;
        expect(initialBulge.abs(), greaterThan(1e-6));
        expect(find.byKey(const ValueKey('wall-arc-flip')), findsOneWidget);

        await arc_ui.button(tester, 'wall-arc-flip');
        expect(
          workspace.overlay(tester).activeWallArcBulge!,
          closeTo(-initialBulge, 1e-8),
        );

        // Also enter exact value and confirm reversed side is kept
        await arc_ui.button(tester, 'wall-arc-dimension-badge');
        await arc_ui.enter(tester, '0.75');
        await arc_ui.button(tester, 'wall-arc-dimension-save');
        final exactBeforeFlip = workspace.overlay(tester).activeWallArcBulge!;
        await arc_ui.button(tester, 'wall-arc-flip');
        expect(
          workspace.overlay(tester).activeWallArcBulge!,
          closeTo(-exactBeforeFlip, 1e-8),
        );

        await arc_ui.button(tester, 'wall-arc-confirm');
        expect(model.project.activeStorey.walls, hasLength(1));
        expect(
          model.project.activeStorey.walls.single.arcBulge,
          closeTo(-exactBeforeFlip, 1e-8),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Existing already-curved wall and CAD arc can flip curve direction directly, via Curve HUD, and via side tap',
      (tester) async {
        final curvedWall = editing
            .wall('w1', const Offset(-2, 0), const Offset(2, 0))
            .copyWith(arcBulge: 0.4);
        final cadArc = const ArchitectCadPrimitive(
          id: 'a1',
          type: CadPrimitiveType.arc,
          startPoint: Offset(-2, -2),
          endPoint: Offset(2, -2),
          arcBulge: 0.35,
        );
        final model = editing.seeded(
          ArchitectStorey(
            id: 's',
            name: '',
            walls: [curvedWall],
            cadPrimitives: [cadArc],
          ),
        );
        addTearDown(model.dispose);
        await arc_ui.open(tester, model, 'bg', const Size(390, 844));

        // 1. Select existing already-curved wall -> quick flip reverses direction cleanly
        await tester.tapAt(
          workspace.screen(tester, curvedWall.centerPointAt(.5)),
        );
        await tester.pumpAndSettle();
        await tools.selectionAction(tester, 'wall-arc-flip-selected');
        expect(
          model.project.activeStorey.walls.single.arcBulge,
          closeTo(-0.4, 1e-8),
        );
        model.undo();
        await tester.pumpAndSettle();
        expect(
          model.project.activeStorey.walls.single.arcBulge,
          closeTo(0.4, 1e-8),
        );

        // 2. Re-enter Curve on already-curved wall, set new rise, flip via HUD & side tap
        await tools.selectionAction(tester, 'wall-curve');
        expect(find.byType(ArchitectWallArcDimensionDialog), findsOneWidget);
        await arc_ui.enter(tester, '0.75');
        await arc_ui.button(tester, 'wall-arc-dimension-save');

        final overlayBefore = tester.widget<ArchitectCurvingEdgeOverlay>(
          find.byType(ArchitectCurvingEdgeOverlay),
        );
        final dyBefore = (overlayBefore.handlePos - overlayBefore.chordMid).dy;
        expect(find.byKey(const ValueKey('architect-curving-flip')), findsOneWidget);

        // Flip via HUD button
        await arc_ui.button(tester, 'architect-curving-flip');
        final overlayFlipped = tester.widget<ArchitectCurvingEdgeOverlay>(
          find.byType(ArchitectCurvingEdgeOverlay),
        );
        expect(
          (overlayFlipped.handlePos - overlayFlipped.chordMid).dy * dyBefore,
          lessThan(0),
        );

        // Tap on the original side of the chord switches bulge back toward tapped side
        await tester.tapAt(workspace.screen(tester, const Offset(0, -1.5)));
        await tester.pumpAndSettle();
        final overlayTapped = tester.widget<ArchitectCurvingEdgeOverlay>(
          find.byType(ArchitectCurvingEdgeOverlay),
        );
        expect(
          (overlayTapped.handlePos - overlayTapped.chordMid).dy *
              (overlayFlipped.handlePos - overlayFlipped.chordMid).dy,
          lessThan(0),
        );

        await arc_ui.button(tester, 'architect-command-apply');
        final editedWall = model.project.activeStorey.walls.single;
        expect(editedWall.arc!.sagitta, closeTo(0.75, 1e-8));
        expect(editedWall.arcBulge, closeTo(0.375, 1e-8));

        // 3. Select existing CAD arc -> flip curve direction & re-curve are available
        await tester.tapAt(workspace.screen(tester, const Offset(0, -2.7)));
        await tester.pumpAndSettle();
        await tools.selectionAction(tester, 'wall-arc-flip-selected');
        expect(
          model.project.activeStorey.cadPrimitives.single.arcBulge,
          closeTo(-0.35, 1e-8),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
