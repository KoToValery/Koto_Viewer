import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/core/platform/desktop_file_drop_service.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/screens/architect_workspace_screen.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/dxf_viewer/models/dxf_models.dart';
import 'package:kotoview/src/features/structural_designer/models/structural_bim_context.dart';
import 'package:kotoview/src/features/structural_designer/models/structural_element.dart';
import 'package:kotoview/src/features/structural_designer/structural_designer_screen.dart';
import 'architect_tool_test_helper.dart' as tool_ui;

ArchitectProject _sampleProject({List<ArchitectWall> walls = const []}) =>
    ArchitectProject(
      id: 'pkg3-proj',
      name: 'Desktop Package 3 Test',
      activeStoreyId: 's0',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      storeys: [
        ArchitectStorey(
          id: 's0',
          name: 'Ground',
          walls: walls,
        ),
      ],
    );

Future<ArchitectCommandController> _pumpArchitectWorkspace(
  WidgetTester tester, {
  required Size size,
  ArchitectProject? project,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final model = ArchitectCommandController(project ?? _sampleProject());
  addTearDown(model.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ArchitectWorkspaceScreen(commandController: model),
    ),
  );
  await tester.pumpAndSettle();
  return model;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Architect2dPainter isolates model-layer repaints from interaction hover', () {
    final project = _sampleProject();
    final updatedProject = _sampleProject(
      walls: const [
        ArchitectWall(
          id: 'w1',
          startPoint: Offset.zero,
          endPoint: Offset(4, 0),
        ),
      ],
    );

    final baseModelPainter = Architect2dPainter(
      project: project,
      layer: ArchitectPaintLayer.model,
      activeTool: ArchitectTool.wall,
    );
    final hoverOnlyModelPainter = Architect2dPainter(
      project: project,
      layer: ArchitectPaintLayer.model,
      activeTool: ArchitectTool.wall,
      newPointCandidate: const Offset(2, 1),
      componentPreview: const ArchitectComponentInstance(
        id: 'preview',
        definitionId: 'sofa',
        position: Offset(1, 1),
      ),
      wallCutLine: const (Offset.zero, Offset(2, 2)),
      mirrorAxisLine: const (Offset.zero, Offset(0, 3)),
    );
    expect(hoverOnlyModelPainter.shouldRepaint(baseModelPainter), isFalse);

    final mutatedModelPainter = Architect2dPainter(
      project: updatedProject,
      layer: ArchitectPaintLayer.model,
      activeTool: ArchitectTool.wall,
    );
    expect(mutatedModelPainter.shouldRepaint(baseModelPainter), isTrue);

    final interactionPainter = Architect2dPainter(
      project: project,
      layer: ArchitectPaintLayer.interaction,
      activeTool: ArchitectTool.wall,
      newPointCandidate: const Offset(2, 1),
    );
    expect(interactionPainter.shouldRepaint(interactionPainter), isTrue);
  });

  testWidgets(
    'Architect desktop status bar, inspector panel, Ctrl+I, selection, and phone breakpoint',
    (tester) async {
      final wall = const ArchitectWall(
        id: 'w1',
        startPoint: Offset.zero,
        endPoint: Offset(4, 0),
      );
      final model = await _pumpArchitectWorkspace(
        tester,
        size: const Size(1280, 800),
        project: _sampleProject(walls: [wall]),
      );

      expect(find.byKey(const ValueKey('desktop-status-bar')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('architect-desktop-inspector')),
        findsOneWidget,
      );

      // Hovering over the canvas updates status-bar live coordinates without touching model history.
      final canvasFinder = find.byKey(const ValueKey('architect-canvas'));
      final center = tester.getCenter(canvasFinder);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: center);
      await mouse.moveTo(center + const Offset(40, -25));
      await tester.pump();
      final coordsWidget = tester.widget<Text>(
        find.byKey(const ValueKey('desktop-status-coords')),
      );
      expect(coordsWidget.data, isNot('X: —   Y: —'));
      expect(coordsWidget.data, contains('X:'));

      // Status bar Snap, Ortho, and Grid pills toggle cleanly.
      await tester.tap(find.byKey(const ValueKey('desktop-status-snap')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('desktop-status-ortho')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('desktop-status-grid')));
      await tester.pump();

      // Ctrl+I hides and re-shows the docked right inspector.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-desktop-inspector')),
        findsNothing,
      );

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-desktop-inspector')),
        findsOneWidget,
      );

      // Select the wall with Select tool -> Inspector shows quick actions and deletes on click.
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.byTooltip(l10n.architectToolSelect).first);
      await tester.pumpAndSettle();
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-inspector-properties')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('architect-inspector-delete')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('architect-inspector-delete')),
      );
      await tester.pumpAndSettle();
      expect(model.project.activeStorey.walls, isEmpty);

      // On phone width (390x844), both desktop status bar and inspector panel stay hidden.
      await _pumpArchitectWorkspace(tester, size: const Size(390, 844));
      expect(find.byKey(const ValueKey('desktop-status-bar')), findsNothing);
      expect(
        find.byKey(const ValueKey('architect-desktop-inspector')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Structural desktop status bar displays live hover coordinates in Select mode and toggles Snap',
    (tester) async {
      const bounds = Rect.fromLTWH(0, 0, 10000, 10000);
      final document = DxfDocument(
        entities: [],
        layers: {},
        blocks: {},
        headerVars: {},
        bounds: bounds,
        entityStats: {},
      );
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const storey = StoreyLevel(id: 's1', name: 'Ground');
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: StructuralDesignerScreen(
            document: document,
            initialProject: StructuralProject(storeys: [storey]),
            bimContext: StructuralBimContext(
              underlaysByStorey: {storey.id: document},
              projectBounds: bounds,
              cadUnitsPerMeter: 1000,
              onProjectChanged: (_) {},
              onLayerVisibilityChanged: (_, _) {},
              onWallsDetected: (_) {},
              onExport: (_, _, _) async {},
              onManageStoreys: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('desktop-status-bar')), findsOneWidget);
      final viewport = find.byKey(const ValueKey('construction-viewport-input'));
      final center = tester.getCenter(viewport);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: center);
      await mouse.moveTo(center + const Offset(30, 15));
      await tester.pump();

      final coords = tester.widget<Text>(
        find.byKey(const ValueKey('desktop-status-coords')),
      );
      expect(coords.data, isNot('X: —   Y: —'));
      expect(coords.data, contains('X:'));

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.byKey(const ValueKey('desktop-status-snap')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.snapDisabledTooltip), findsOneWidget);
    },
  );

  test('DesktopFileDropService routes drops to topmost registered listener', () {
    final service = DesktopFileDropService.instance;
    final firstCalls = <List<String>>[];
    final secondCalls = <List<String>>[];
    void firstListener(List<String> paths) => firstCalls.add(paths);
    void secondListener(List<String> paths) => secondCalls.add(paths);

    service.addListener(firstListener);
    service.addListener(secondListener);
    service.dispatchDroppedPaths(const [r'C:\tmp\plan.dxf']);

    expect(firstCalls, isEmpty);
    expect(secondCalls, [
      [r'C:\tmp\plan.dxf'],
    ]);

    service.removeListener(secondListener);
    service.dispatchDroppedPaths(const [r'C:\tmp\site.dwg']);
    expect(firstCalls, [
      [r'C:\tmp\site.dwg'],
    ]);

    service.removeListener(firstListener);
  });

  testWidgets(
    'ArchitectWorkspaceScreen shows localized error SnackBar when unsupported file is dropped',
    (tester) async {
      await _pumpArchitectWorkspace(tester, size: const Size(1280, 800));
      final l10n = lookupAppLocalizations(const Locale('en'));

      DesktopFileDropService.instance.dispatchDroppedPaths(
        const [r'C:\nonexistent\notes.txt'],
      );
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.architectUnderlayUnsupportedFormat),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Windows mouse wall drafting opens modal with direct size input, leading line, and flip',
    (tester) async {
      final model = await _pumpArchitectWorkspace(
        tester,
        size: const Size(1280, 800),
      );

      await tool_ui.choose(tester, Icons.line_weight_rounded);

      final canvasFinder = find.byKey(const ValueKey('architect-canvas'));
      final center = tester.getCenter(canvasFinder);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: center);

      // Click start and end points of a wall with mouse.
      await mouse.down(center);
      await mouse.up();
      await tester.pump();
      await mouse.moveTo(center + const Offset(120, 0));
      await mouse.down(center + const Offset(120, 0));
      await mouse.up();
      await tester.pumpAndSettle();

      // Modal review panel appears with exact size input, leading line reference, and flip.
      expect(find.byKey(const ValueKey('wall-length-input')), findsOneWidget);
      expect(find.byKey(const ValueKey('wall-panel-reference')), findsOneWidget);
      expect(find.byKey(const ValueKey('wall-panel-flip')), findsOneWidget);
      expect(find.byKey(const ValueKey('wall-panel-curve')), findsOneWidget);

      // Type exact length via hardware keyboard, change leading line to Outer, and Flip exterior side.
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await tester.sendKeyEvent(LogicalKeyboardKey.period);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('wall-panel-reference-outer')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('wall-panel-flip')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('wall-end')));
      await tester.pumpAndSettle();

      final placed = model.project.activeStorey.walls.single;
      expect(placed.length, closeTo(4.5, 1e-6));
      expect(placed.referenceLine, WallReferenceLine.outer);
      expect(placed.exteriorSide, WallExteriorSide.right);
      expect(find.byKey(const ValueKey('wall-length-input')), findsNothing);
    },
  );
}
