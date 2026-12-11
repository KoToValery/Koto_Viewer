import 'architect_arc_dimension_ui_test.dart' as arc_ui;
import 'architect_projection_test_helper.dart' as projection;
import 'architect_tool_test_helper.dart' as tools;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/core/l10n/l10n_extensions.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/screens/architect_workspace_screen.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_drawing_publisher.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_composer.dart';
import 'package:kotoview/src/features/architect/services/architect_workspace_view_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_annotation_settings.dart';
import 'package:kotoview/src/features/architect/widgets/architect_ceiling_drafting_bar.dart';
import 'package:kotoview/src/features/architect/widgets/architect_ceiling_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_candidate_picker.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_editor.dart';
import 'package:kotoview/src/features/architect/widgets/architect_sheet_viewport.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_workspace_view_bar.dart';
import 'package:kotoview/src/features/bim_editing/interaction/bim_pointer_interaction.dart';
import 'package:kotoview/src/features/bim_editing/interaction/bim_viewport_controller.dart';
import 'package:kotoview/src/features/bim_editing/widgets/bim_editing_viewport.dart';
import 'package:kotoview/src/features/structural_designer/rendering/structural_pointer_painter.dart';
import 'package:shared_preferences/shared_preferences.dart';

ArchitectProject _ceilingProject({bool hasCeilingPlan = false}) =>
    ArchitectProject(
      id: 'p_ceil',
      name: 'Ceiling House',
      createdAt: DateTime(2026, 11, 20),
      updatedAt: DateTime(2026, 11, 20),
      activeStoreyId: 's0',
      storeys: [
        ArchitectStorey(
          id: 's0',
          name: '±0.00',
          elevation: 0.0,
          height: 3.0,
          hasCeilingPlan: hasCeilingPlan,
          ceilings: const [
            ArchitectSuspendedCeiling(
              id: 'c1',
              type: SuspendedCeilingType.armstrong,
              polygon: [Offset(0, 0), Offset(4, 0), Offset(4, 3), Offset(0, 3)],
              dropFromUpperSlab: 0.25,
            ),
          ],
        ),
        const ArchitectStorey(
          id: 's1',
          name: '+3.00',
          elevation: 3.0,
          height: 2.8,
          slabs: [
            ArchitectSlab(
              id: 'slab_upper',
              polygon: [
                Offset(-1, -1),
                Offset(6, -1),
                Offset(6, 5),
                Offset(-1, 5),
              ],
              thickness: 0.20,
            ),
          ],
        ),
      ],
    );

const _referenceWall = ArchitectWall(
  id: 'wall',
  startPoint: Offset(0.5, 4),
  endPoint: Offset(3, 4),
);

ArchitectProject _ceilingProjectWithWall() {
  final project = _ceilingProject(hasCeilingPlan: true);
  return project.updateActiveStorey(
    project.activeStorey.copyWith(walls: const [_referenceWall]),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'Ceiling plan guards wall commits and keeps floor editing available',
    () {
      final controller = ArchitectCommandController(_ceilingProjectWithWall());
      final view = ArchitectWorkspaceViewController(controller);
      addTearDown(controller.dispose);
      addTearDown(view.dispose);
      view.setPlanMode(ArchitectPlanMode.ceilingServices);
      final wall = view.project.activeStorey.walls.single;
      final originalHistory = controller.undoCount;
      final move = UpdateArchitectWall(
        storeyId: 's0',
        wall: wall.copyWith(
          startPoint: wall.startPoint + const Offset(0, 1),
          endPoint: wall.endPoint + const Offset(0, 1),
        ),
      );
      view.execute(move);
      view.commit(
        view.project.updateActiveStorey(
          view.project.activeStorey.copyWith(walls: const []),
        ),
      );
      expect(
        view.project.activeStorey.walls.single.startPoint,
        wall.startPoint,
      );
      expect(controller.undoCount, originalHistory);

      view.setPlanMode(ArchitectPlanMode.floor);
      view.execute(move);
      expect(
        view.project.activeStorey.walls.single.startPoint,
        move.wall.startPoint,
      );
      expect(controller.undoCount, originalHistory + 1);
      view.undo();
      expect(
        view.project.activeStorey.walls.single.startPoint,
        wall.startPoint,
      );
    },
  );

  testWidgets('Layout ceiling text sizes match the working plan and sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final l = await AppLocalizations.delegate.load(const Locale('bg'));
    const drawing = ArchitectSavedDrawing(
      id: 'ceiling:s0',
      sourceId: 's0',
      kind: ArchitectDrawingKind.plan,
      ceilingPlan: true,
    );
    const placement = ArchitectDrawingPlacement(
      id: 'p',
      drawingId: 'ceiling:s0',
      frame: Rect.fromLTWH(10, 10, 120, 100),
      anchor: Offset.zero,
      scale: 50,
    );
    final controller = ArchitectCommandController(
      _ceilingProject(hasCeilingPlan: true).copyWith(
        document: ArchitectDocument(
          profileMm: const {'ordinary': 2.8},
          viewScales: const {'plan:s0': 500},
          drawings: const [drawing],
          sheets: [
            ArchitectSheet(id: 's', placements: const [placement]),
          ],
        ),
      ),
    );
    addTearDown(controller.dispose);

    void expectSizes(double mm) {
      final project = controller.project;
      final workingCanvas = ArchitectVectorCanvas();
      Architect2dPainter(
        project: project,
        activeTool: ArchitectTool.select,
        planMode: ArchitectPlanMode.ceilingServices,
        zoomScale: 80,
        l10n: l,
        layer: ArchitectPaintLayer.model,
        paintGrid: false,
      ).paint(workingCanvas, const Size(800, 600));
      final working = workingCanvas.operations
          .whereType<ArchitectVectorText>()
          .where((text) => text.role == 'ceiling')
          .toList();
      expect(working, hasLength(2));
      for (final scale in [50, 100]) {
        final paper =
            ArchitectSheetComposer.placementContent(
                  project,
                  placement.copyWith(scale: scale),
                  l,
                ).operations
                .whereType<ArchitectVectorText>()
                .where((text) => text.role == 'ceiling')
                .toList();
        expect(
          paper.map((text) => text.text),
          working.map((text) => text.text),
        );
        for (var i = 0; i < paper.length; i++) {
          expect(
            paper[i].size * ArchitectDrawingScale.fontCapRatio,
            closeTo(mm * 50 / scale, 1e-8),
          );
          expect(working[i].size, closeTo(paper[i].size * scale / 1000, 1e-8));
        }
      }
    }

    expectSizes(2.8);
    final initial = controller.project;
    controller.replaceView(
      initial.copyWith(
        document: initial.document.copyWith(
          viewScales: {...initial.document.viewScales, drawing.sourceKey: 100},
        ),
      ),
    );
    expectSizes(2.8);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bg'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showArchitectTypographySettings(context, controller),
              child: Text(l.architectLayoutFonts),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(l.architectLayoutFonts));
    await tester.pumpAndSettle();
    expect(find.text(l.architectCategoryCeilings), findsOneWidget);
    final increase = find.byKey(const ValueKey('architect-font-inc-ceiling'));
    await tester.ensureVisible(increase);
    await tester.tap(increase);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-layout-fonts-save')));
    await tester.pumpAndSettle();

    expect(controller.project.document.profileMm, {
      'ordinary': 2.8,
      'ceiling': 2.9,
    });
    expectSizes(2.9);
    controller.undo();
    expectSizes(2.8);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bg'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ArchitectWorkspaceScreen(commandController: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l.architectSheets));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.architectSheets));
    await tester.pumpAndSettle();
    final viewport = find.byType(ArchitectSheetViewport);
    final input = find.byKey(const ValueKey('architect-sheet-viewport-input'));
    final tapPoint =
        tester.getTopLeft(input) +
        tester
            .state<ArchitectSheetViewportState>(viewport)
            .paperToScreen(placement.frame.center);
    await tester.tapAt(tapPoint);
    await tester.pump();
    await tester.tapAt(tapPoint);
    await tester.pumpAndSettle();
    expect(viewport, findsNothing);
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<Architect2dPainter>()
        .firstWhere((painter) => painter.layer == ArchitectPaintLayer.model);
    expect(painter.planMode, ArchitectPlanMode.ceilingServices);
    expect(painter.drawingViewKey, drawing.sourceKey);
  });

  for (final locale in const [Locale('bg'), Locale('en')]) {
    testWidgets(
      'Plan menu switches floor and ceiling on phone (${locale.languageCode})',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = ArchitectCommandController(_ceilingProject());
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ArchitectWorkspaceScreen(commandController: controller),
          ),
        );
        await tester.pumpAndSettle();

        final l = await AppLocalizations.delegate.load(locale);
        final plan = find.byKey(const ValueKey('architect-view-plan'));
        Finder entry(String id) => find.byWidgetPredicate(
          (widget) =>
              widget is CheckedPopupMenuItem<String> && widget.value == id,
        );
        expect(
          find.byKey(const ValueKey('architect-plan-mode-switch')),
          findsNothing,
        );
        await tester.tap(plan);
        await tester.pumpAndSettle();
        await tester.tap(entry('ceiling:s0'));
        await tester.pumpAndSettle();

        expect(
          find.text('±0.00 · ${l.architectCeilingPlanShort}'),
          findsOneWidget,
        );
        expect(controller.project.activeStorey.hasCeilingPlan, isFalse);

        await tester.tap(plan);
        await tester.pumpAndSettle();
        await tester.tap(entry('s0'));
        await tester.pumpAndSettle();
        expect(
          find.text('±0.00 · ${l.architectCeilingPlanShort}'),
          findsNothing,
        );

        await tester.tap(plan);
        await tester.pumpAndSettle();
        expect(find.text(l.architectAddCeilingPlan), findsOneWidget);
        await tester.tap(find.text(l.architectAddCeilingPlan));
        await tester.pumpAndSettle();

        expect(controller.project.storeys.first.hasCeilingPlan, isTrue);

        // Re-opening Plan menu shows the nested Ceilings & MEP sub-plan entry.
        await tester.tap(find.byKey(const ValueKey('architect-view-plan')));
        await tester.pumpAndSettle();
        expect(find.text(l.architectCeilingPlan), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('ArchitectCeilingDraftingBar and PropertiesDialog work on phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final project = _ceilingProject(hasCeilingPlan: true);
    var ceiling = project.storeys.first.ceilings.first.copyWith(
      elevationAnchor: CeilingElevationAnchor.clearHeight,
      clearHeight: 2.62,
    );
    ArchitectSuspendedCeiling? applied;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bg'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ArchitectCeilingDraftingBar(
                  type: ceiling.type,
                  fromRoom: true,
                  dropFromUpperSlab: ceiling.dropFromUpperSlab,
                  onTypeChanged: (t) => ceiling = ceiling.copyWith(type: t),
                  onFromRoomChanged: (_) {},
                  onDropChanged: (d) =>
                      ceiling = ceiling.copyWith(dropFromUpperSlab: d),
                  onProperties: () {
                    showDialog<void>(
                      context: context,
                      builder: (_) => ArchitectCeilingPropertiesDialog(
                        project: project,
                        ceiling: ceiling,
                        onApply: (next) {
                          applied = next;
                          return true;
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final propsBtn = find.byKey(const ValueKey('ceiling-draft-properties'));
    await tester.ensureVisible(propsBtn);
    await tester.pumpAndSettle();
    await tester.tap(propsBtn);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('architect-ceiling-properties-dialog')),
      findsOneWidget,
    );
    final clearHeight = find.byKey(const ValueKey('ceiling-prop-clear-height'));
    expect(tester.widget<TextFormField>(clearHeight).controller!.text, '2.62');
    final defaultHeight = find.widgetWithText(ChoiceChip, '2.55 m');
    expect(defaultHeight, findsOneWidget);
    for (final height in ['2.40 m', '2.70 m', '3.00 m']) {
      expect(find.widgetWithText(ChoiceChip, height), findsNothing);
    }
    await tester.ensureVisible(defaultHeight);
    await tester.pumpAndSettle();
    await tester.tap(defaultHeight);
    await tester.pumpAndSettle();

    final tile60x120 = find.text('60×120');
    expect(tile60x120, findsOneWidget);
    await tester.ensureVisible(tile60x120);
    await tester.pumpAndSettle();
    await tester.tap(tile60x120);
    await tester.pumpAndSettle();

    final annotation = find.byKey(const ValueKey('ceiling-prop-annotation'));
    await tester.ensureVisible(annotation);
    await tester.pumpAndSettle();
    final automaticText =
        'Мрежа 60×120\nH=${project.formatLength(ArchitectSuspendedCeiling.defaultClearHeight)}';
    String fieldText() =>
        tester.widget<TextFormField>(annotation).controller!.text;
    expect(fieldText(), automaticText);
    final l10n = AppLocalizations.of(tester.element(annotation))!;
    await tester.enterText(annotation, 'Пробен текст');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.architectCeilingAutomaticText));
    await tester.pumpAndSettle();
    expect(fieldText(), automaticText);
    const customText = 'Таван по детайл 3\nH=2.55 m';
    await tester.enterText(annotation, customText);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ceiling-prop-apply')));
    await tester.pumpAndSettle();

    expect(applied, isNotNull);
    expect(applied!.clearHeight, ArchitectSuspendedCeiling.defaultClearHeight);
    expect(applied!.tileLength, closeTo(1.20, 1e-6));
    final restored = ArchitectSuspendedCeiling.fromJson(applied!.toJson());
    expect(restored.customAnnotation, customText);
    const drawing = ArchitectSavedDrawing(
      id: 'ceiling:s0',
      sourceId: 's0',
      kind: ArchitectDrawingKind.plan,
      ceilingPlan: true,
    );
    String publishedText(ArchitectSuspendedCeiling ceiling) {
      final model = project.updateActiveStorey(
        project.activeStorey.copyWith(ceilings: [ceiling]),
      );
      return ArchitectDrawingPublisher.build(model, drawing, 100, l10n)
          .operations
          .whereType<ArchitectVectorText>()
          .where((text) => text.role == 'ceiling')
          .map((text) => text.text)
          .join('\n');
    }

    expect(publishedText(restored), customText);
    final gypsum = restored.copyWith(
      type: SuspendedCeilingType.gypsumBoard,
      clearCustomAnnotation: true,
    );
    expect(
      publishedText(gypsum),
      'Гипсокартон\nH=${project.formatLength(gypsum.clearHeight)}',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Architect2dPainter renders ceilingServices and floor modes cleanly',
    (tester) async {
      final project = _ceilingProject(hasCeilingPlan: true);
      for (final mode in ArchitectPlanMode.values) {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('bg'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(
                  painter: Architect2dPainter(
                    project: project,
                    activeTool: ArchitectTool.ceiling,
                    planMode: mode,
                    zoomScale: 30.0,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(find.byType(ArchitectWorkspaceViewBar), findsNothing);
    },
  );

  testWidgets('Ceiling plan locks walls and still snaps grid origins to them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = ArchitectCommandController(_ceilingProjectWithWall());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ArchitectWorkspaceScreen(commandController: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-view-plan')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<String> && w.value == 'ceiling:s0',
      ),
    );
    await tester.pumpAndSettle();

    final viewport = find.byWidgetPredicate(
      (w) =>
          w is BimEditingViewport &&
          w.inputKey == const ValueKey('architect-viewport-input'),
    );
    final box = tester.renderObject<RenderBox>(viewport);
    final camera =
        tester.widget<BimEditingViewport>(viewport).controller
            as BimViewportController;
    Offset wallMidpoint() => box.localToGlobal(
      camera.toScreen(
        (_referenceWall.startPoint + _referenceWall.endPoint) / 2,
      ),
    );
    await tester.tapAt(wallMidpoint());
    await tester.pumpAndSettle();
    final wallActions = find.byKey(
      const ValueKey('architect-wall-floating-actions'),
    );
    expect(wallActions, findsNothing);
    await tools.chooseCategory(tester, ArchitectToolCategory.build);
    final wallTool = find.byKey(const ValueKey('architect-tool-wall'));
    expect(wallTool, findsNothing);
    await tester.tapAt(
      box.localToGlobal(camera.toScreen(const Offset(2, 1.5))),
    );
    await tester.pumpAndSettle();
    final pickOrigin = find.byKey(const ValueKey('ceiling-pick-origin'));
    await tester.ensureVisible(pickOrigin);
    await tester.pumpAndSettle();
    await tester.tap(pickOrigin);
    await tester.pumpAndSettle();
    expect(
      tester.widget<BimEditingViewport>(viewport).touchHoldToPlace,
      isTrue,
    );

    ArchitectSuspendedCeiling ceiling() =>
        controller.project.activeStorey.ceilings.single;
    final cameraBeforePan = camera.translation;
    final pan = await tester.startGesture(
      box.localToGlobal(Offset(40, box.size.height - 65)),
    );
    await pan.moveBy(const Offset(-35, -20));
    await pan.up();
    await tester.pumpAndSettle();
    expect(camera.translation, isNot(cameraBeforePan));
    expect(ceiling().gridOrigin, isNull);

    final corner = ceiling().polygon[2];
    final tip = camera.toScreen(corner);
    final nearFinger = box.localToGlobal(
      tip + const Offset(5, BimPointerInteraction.touchClearancePx + 4),
    );
    final cameraBeforeHold = camera.translation;
    final gesture = await tester.startGesture(nearFinger - const Offset(32, 0));
    await tester.pump(BimPointerInteraction.placementHoldDuration);
    await gesture.moveTo(nearFinger);
    await tester.pump();

    final marker =
        tester
                .widget<CustomPaint>(
                  find.byKey(const ValueKey('architect-offset-pointer')),
                )
                .painter!
            as StructuralPointerPainter;
    expect(marker.placementPos, tip);
    expect(marker.snappedPos, tip);
    expect(
      marker.touchPos.dy - marker.targetPos.dy,
      BimPointerInteraction.touchClearancePx,
    );
    expect(camera.translation, cameraBeforeHold);
    expect(ceiling().gridOrigin, isNull);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(ceiling().gridOrigin, corner);
    expect(ceiling().gridCentered, isFalse);
    expect(
      find.byKey(const ValueKey('architect-offset-pointer')),
      findsNothing,
    );
    controller.undo();
    expect(ceiling().gridOrigin, isNull);
    controller.redo();
    expect(ceiling().gridOrigin, corner);
    await tester.pumpAndSettle();

    await tester.ensureVisible(pickOrigin);
    await tester.tap(pickOrigin);
    await tester.pumpAndSettle();
    final wallEnd = _referenceWall.endPoint;
    final mouseTarget = box.localToGlobal(
      camera.toScreen(wallEnd) + const Offset(-4, 3),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: mouseTarget - const Offset(20, 0));
    await mouse.moveTo(mouseTarget);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('architect-desktop-snap-pointer')),
      findsOneWidget,
    );
    await mouse.down(mouseTarget);
    await mouse.up();
    await mouse.removePointer();
    await tester.pumpAndSettle();
    expect(ceiling().gridOrigin, wallEnd);

    await tools.choose(tester, Icons.square_foot_rounded);
    await tester.pumpAndSettle();
    await tester.tapAt(
      box.localToGlobal(camera.toScreen(_referenceWall.startPoint)),
    );
    await tester.pump();
    await tester.tapAt(box.localToGlobal(camera.toScreen(wallEnd)));
    await tester.pump();
    expect(find.textContaining('L = 2.50 m'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('architect-view-plan')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<String> && w.value == 's0',
      ),
    );
    await tester.pumpAndSettle();
    await tools.chooseCategory(tester, ArchitectToolCategory.build);
    expect(wallTool, findsOneWidget);
    await tester.tapAt(wallMidpoint());
    await tester.pumpAndSettle();
    expect(wallActions, findsOneWidget);
  });

  testWidgets(
    'Ceiling bottom actions apply exact values and retain vertex drag and pan',
    (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = ArchitectCommandController(
        _ceilingProject(hasCeilingPlan: true),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('bg'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ArchitectWorkspaceScreen(commandController: controller),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Ceilings & MEP mode so the suspended ceiling is selectable/editable.
      await tester.tap(find.byKey(const ValueKey('architect-view-plan')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is CheckedPopupMenuItem<String> &&
              widget.value == 'ceiling:s0',
        ),
      );
      await tester.pumpAndSettle();

      final viewportFinder = find.descendant(
        of: find.byType(ArchitectWorkspaceScreen),
        matching: find.byWidgetPredicate(
          (w) =>
              w is BimEditingViewport &&
              w.inputKey == const ValueKey('architect-viewport-input'),
        ),
      );
      final viewportBox = tester.renderObject<RenderBox>(viewportFinder);
      BimViewportController cameraOf() =>
          tester.widget<BimEditingViewport>(viewportFinder).controller
              as BimViewportController;
      Offset toGlobalScreen(Offset model) =>
          viewportBox.localToGlobal(cameraOf().toScreen(model));

      // Tap inside ceiling c1 to select it and enter polygon editing.
      await tester.tapAt(toGlobalScreen(const Offset(2.0, 1.5)));
      await tester.pumpAndSettle();
      expect(find.byType(ArchitectCeilingDraftingBar), findsNothing);
      expect(find.byKey(const ValueKey('polygon-edit-close')), findsNothing);
      expect(
        find.byKey(const ValueKey('architect-polygon-angle-lock')),
        findsNothing,
      );
      final selection = find.byKey(const ValueKey('architect-selection-bar'));
      Finder bottomAction(String id) =>
          find.descendant(of: selection, matching: find.byKey(ValueKey(id)));

      final heightAction = bottomAction('ceiling-edit-height');
      await tester.ensureVisible(heightAction);
      await tester.tap(heightAction);
      await tester.pumpAndSettle();
      for (final digit in '0.32'.split('')) {
        await tester.tap(find.byKey(ValueKey('bim-number-key-$digit')));
        await tester.pump();
      }
      final beforeHeight = controller.undoCount;
      await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
      await tester.pumpAndSettle();
      ArchitectSuspendedCeiling ceiling() =>
          controller.project.activeStorey.ceilings.single;
      expect(ceiling().dropFromUpperSlab, closeTo(.32, 1e-8));
      expect(controller.undoCount, beforeHeight + 1);

      final offsetAction = bottomAction('polygon-edge-offset');
      await tester.ensureVisible(offsetAction);
      await tester.tap(offsetAction);
      await tester.pumpAndSettle();
      for (final digit in '0.15'.split('')) {
        await tester.tap(find.byKey(ValueKey('shape-key-$digit')));
        await tester.pump();
      }
      final beforeOffset = controller.undoCount;
      final polygonBeforeOffset = ceiling().polygon;
      await tester.tap(find.byKey(const ValueKey('shape-save')));
      await tester.pumpAndSettle();
      expect(ceiling().polygon, isNot(polygonBeforeOffset));
      expect(controller.undoCount, beforeOffset + 1);
      expect(bottomAction('polygon-edge-offset'), findsOneWidget);

      final initialCameraOffset = cameraOf().translation;
      final originalCorner =
          controller.project.storeys.first.ceilings.first.polygon[2];

      // Drag ceiling vertex (4, 3) using touch input; must move vertex without panning screen.
      final vertexGesture = await tester.startGesture(
        toGlobalScreen(originalCorner),
        kind: PointerDeviceKind.touch,
      );
      await vertexGesture.moveBy(const Offset(45, 0));
      await tester.pump();
      await vertexGesture.up();
      await tester.pumpAndSettle();

      expect(cameraOf().translation, initialCameraOffset);
      final updatedCorner =
          controller.project.storeys.first.ceilings.first.polygon[2];
      expect(updatedCorner.dx, greaterThan(originalCorner.dx + 0.1));

      final curveAction = bottomAction('architect-contour-curve');
      await tester.ensureVisible(curveAction);
      await tester.tap(curveAction);
      await tester.pumpAndSettle();
      await arc_ui.enter(tester, '0.20');
      final beforeCurve = controller.undoCount;
      await arc_ui.button(tester, 'wall-arc-dimension-save');
      expect(ceiling().bulges?.any((bulge) => bulge.abs() > 0), isTrue);
      expect(controller.undoCount, beforeCurve + 1);
      expect(
        find.byKey(const ValueKey('architect-command-apply')),
        findsNothing,
      );

      // Drag empty canvas outside ceiling & handles; viewport camera must pan cleanly.
      final panStart = viewportBox.localToGlobal(
        Offset(24, viewportBox.size.height - 40),
      );
      final panGesture = await tester.startGesture(
        panStart,
        kind: PointerDeviceKind.touch,
      );
      await panGesture.moveBy(const Offset(60, -40));
      await tester.pump();
      await panGesture.up();
      await tester.pumpAndSettle();

      expect(
        (cameraOf().translation - initialCameraOffset).distance,
        greaterThan(20.0),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Ceiling drafting stepper toggles Δh / H on phone and section view shows editable upper/lower dimensions',
    (tester) async {
      tester.view.physicalSize = const Size(420, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var anchor = CeilingElevationAnchor.fromUpperSlab;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('bg'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setLocalState) => ArchitectCeilingDraftingBar(
                type: SuspendedCeilingType.armstrong,
                fromRoom: true,
                elevationAnchor: anchor,
                dropFromUpperSlab: 0.25,
                clearHeight: 2.55,
                onTypeChanged: (_) {},
                onFromRoomChanged: (_) {},
                onAnchorChanged: (next) => setLocalState(() => anchor = next),
                onDropChanged: (_) {},
                onClearHeightChanged: (_) {},
                onProperties: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Δh'), findsOneWidget);
      final anchorToggle = find.byKey(const ValueKey('ceiling-anchor-toggle'));
      await tester.ensureVisible(anchorToggle);
      await tester.pumpAndSettle();
      await tester.tap(anchorToggle);
      await tester.pumpAndSettle();
      expect(find.text('H'), findsOneWidget);

      // Now test Section view selection & interactive upper/lower dynamic dimensions.
      final sectionProject = _ceilingProject(hasCeilingPlan: true).copyWith(
        sections: const [
          ArchitectSection(
            id: 'sec_a',
            name: 'A-A',
            start: Offset(-1, 1.5),
            end: Offset(5, 1.5),
          ),
        ],
      );
      final controller = ArchitectCommandController(sectionProject);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('bg'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ArchitectWorkspaceScreen(commandController: controller),
        ),
      );
      await tester.pumpAndSettle();

      // Switch workspace view to section A-A via UI menu.
      await tester.tap(find.byKey(const ValueKey('architect-view-section')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is CheckedPopupMenuItem<String> && w.value == 'sec_a',
        ),
      );
      await projection.settleProjection(tester);

      final editorFinder = find.byType(ArchitectProjectionEditor);
      final editor = tester.widget<ArchitectProjectionEditor>(editorFinder);
      final ceilingPath = editor.paths['c1']!;
      await tester.tapAt(
        tester.getTopLeft(editorFinder) +
            editor.toScreen(ceilingPath.getBounds().center),
      );
      await projection.settleProjection(tester);
      final picker = find.byType(ArchitectCandidatePicker);
      if (picker.evaluate().isNotEmpty) {
        final options = tester.widget<ArchitectCandidatePicker>(picker);
        final ceiling = options.labels.indexWhere(
          (candidate) => candidate.id == 'c1',
        );
        expect(ceiling, greaterThanOrEqualTo(0));
        options.onIndex(ceiling);
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey('architect-candidate-list')),
        );
        await projection.settleProjection(tester);
      }

      final l = tester.element(find.byType(ArchitectProjectionEditor)).l10n;
      expect(
        find.byKey(const ValueKey('projection-distance-head')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('projection-distance-sill')),
        findsNothing,
      );
      final upper = projection.projectionMeasureBadge(
        tester,
        l.architectCeilingSectionToUpper,
      );
      final floor = projection.projectionMeasureBadge(
        tester,
        l.architectCeilingSectionToFloor,
      );
      expect(upper.overlaps(floor), isFalse);

      // Tap the dimension to the floor and enter a new clear height.
      await tester.tapAt(floor.center);
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();

      final dialog = find.byType(Dialog).last;
      for (final ch in ['2', '.', '2']) {
        await tester.tap(
          find.descendant(
            of: dialog,
            matching: find.byKey(ValueKey('wall-key-$ch')),
          ),
        );
        await tester.pump();
      }
      await tester.tap(
        find.descendant(
          of: dialog,
          matching: find.byKey(const ValueKey('wall-end')),
        ),
      );
      await projection.settleProjection(tester);

      final updated = controller.project.storeys.first.ceilings.first;
      expect(updated.clearHeight, closeTo(2.20, 1e-4));
      // Upper slab underside is at 2.80 -> new drop must auto-recalculate to 0.60 m!
      expect(updated.dropFromUpperSlab, closeTo(0.60, 1e-4));
      expect(tester.takeException(), isNull);
    },
  );
}
