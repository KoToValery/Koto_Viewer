import 'dart:math' as math;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/screens/architect_workspace_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/features/architect/models/architect_grid_axis.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_grid_axis_painter_helper.dart';
import 'package:kotoview/src/features/architect/services/architect_axis_geometry.dart';
import 'package:kotoview/src/features/architect/services/architect_grid_axis_tool.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:kotoview/src/features/architect/widgets/architect_selection_action_bar.dart';
import 'architect_editing_test.dart' as editing;
import 'architect_manual_selection_test.dart' as selection;
import 'architect_workspace_interaction_test.dart' as workspace;

const selected = StructuralGridAxis(
  id: 'axis',
  name: 'A',
  start: Offset(-4, 1),
  end: Offset(4, 1),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Neighbors are nearest per side, ignoring reversed, coincident and crossing lines',
    () {
      const u = Offset(.6, .8), n = Offset(-.8, .6);
      final axis = selected.copyWith(start: -u * 4, end: u * 4);
      StructuralGridAxis parallel(String id, double d) =>
          axis.copyWith(id: id, start: u * 7 + n * d, end: -u * 7 + n * d);
      final axes = [
        axis,
        parallel('far', -8),
        parallel('left', -2),
        parallel('right', 3),
        parallel('far2', 4),
        parallel('same', 0),
        axis.copyWith(id: 'crossing', start: -n * 3, end: n * 3),
      ];
      final neighbors = ArchitectAxisGeometry.neighbors(axis, axes);
      expect(neighbors.map((e) => e.axis.id), ['left', 'right']);
      expect(neighbors[0].distance, closeTo(-2, 1e-8));
      expect(neighbors[1].distance, closeTo(3, 1e-8));
      expect(
        ArchitectAxisGeometry.neighbors(axis, [axis, parallel('only', 4)]),
        hasLength(1),
      );
      expect(ArchitectAxisGeometry.neighbors(axis, [axis]), isEmpty);
    },
  );

  for (final reference in WallReferenceLine.values) {
    test('Move snaps oblique axis to core for $reference wall reference', () {
      final wall = editing
          .wall(
            'wall',
            const Offset(-3, -4),
            const Offset(3, 4),
            exterior: true,
          )
          .copyWith(referenceLine: reference);
      final n = wall.normalVector, u = wall.unitVector;
      final axis = selected.copyWith(
        start: wall.coreCenterStart + n,
        end: wall.coreCenterEnd + n,
      );
      final result = ArchitectAxisGeometry.snapToWall(
        axis: axis,
        delta: -n * .94 + u * .3,
        walls: [wall],
        tolerance: .12,
      )!;
      final start = axis.start + result.delta;
      expect((start - wall.coreCenterStart - u * .3).distance, lessThan(1e-8));
      expect(result.guide, (wall.coreCenterStart, wall.coreCenterEnd));
      expect(
        ArchitectAxisGeometry.snapToWall(
          axis: axis,
          delta: -n * .8,
          walls: [wall],
          tolerance: .12,
        ),
        isNull,
      );
      expect(
        ArchitectAxisGeometry.snapToWall(
          axis: axis,
          delta: u * 30 - n * .94,
          walls: [wall],
          tolerance: .12,
        ),
        isNull,
      );
    });
  }

  test(
    'Axis tool previews and commits the wall snap; magnetic off preserves pointer delta',
    () {
      final model = editing.seeded(
        const ArchitectStorey(
          id: 's',
          name: 'Floor',
          walls: [
            ArchitectWall(
              id: 'w',
              startPoint: Offset(-4, 0),
              endPoint: Offset(4, 0),
            ),
          ],
        ),
        axes: [selected],
      );
      addTearDown(model.dispose);
      final tool = ArchitectGridAxisTool();
      addTearDown(tool.dispose);
      tool.startMoving(selected, const Offset(0, 1));
      tool.updateMoving(
        const Offset(.3, .05),
        model.project.gridAxes,
        100,
        walls: model.project.activeStorey.walls,
      );
      expect(tool.previewAxes(model.project.gridAxes).single.start.dy, 0);
      expect(tool.moveWallGuide, isNotNull);
      model.commit(tool.commitMoving(model.project, false)!);
      expect(model.project.gridAxes.single.start.dy, 0);
      model.undo();
      expect(model.project.gridAxes.single.start, selected.start);
      tool.startMoving(selected, const Offset(0, 1));
      tool.updateMoving(
        const Offset(.3, .05),
        model.project.gridAxes,
        100,
        walls: model.project.activeStorey.walls,
        magnetic: false,
      );
      expect(
        tool.previewAxes(model.project.gridAxes).single.start.dy,
        closeTo(.05, 1e-8),
      );
      expect(tool.moveWallGuide, isNull);
    },
  );

  testWidgets(
    'Axis fan renames and rotates with Undo and no bottom menu or count',
    (tester) async {
      final model = editing.seeded(
        const ArchitectStorey(id: 's', name: 'Floor'),
        axes: [selected],
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await selection.selectTool(tester);
      await workspace.wallTap(tester, const Offset(0, 1));
      expect(
        find.byKey(const ValueKey('architect-selection-context')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('architect-context-menu-btn')),
        findsNothing,
      );
      expect(find.byType(ArchitectSelectionActionBar), findsOneWidget);
      var menu = await selection.holdMenu(tester, const Offset(0, 1));
      expect(
        menu.items.map((i) => i.action),
        containsAll([
          ArchitectRadialAction.rename,
          ArchitectRadialAction.offset,
          ArchitectRadialAction.rotate,
        ]),
      );
      menu.onActionSelected(ArchitectRadialAction.rename);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('architect-axis-value')),
        'A-2',
      );
      await tester.tap(find.byKey(const ValueKey('architect-axis-value-save')));
      await tester.pumpAndSettle();
      expect(model.project.gridAxes.single.name, 'A-2');
      expect(model.undoCount, 1);
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.gridAxes.single.name, 'A');
      menu = await selection.holdMenu(tester, const Offset(0, 1));
      menu.onActionSelected(ArchitectRadialAction.rotate);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-rotation-banner')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('architect-rotation-exact')));
      await tester.pumpAndSettle();
      for (final key in ['3', '7', '.', '5']) {
        await tester.tap(find.byKey(ValueKey('architect-rotation-key-$key')));
        await tester.pump();
      }
      await tester.tap(
        find.byKey(const ValueKey('architect-rotation-angle-apply')),
      );
      await tester.pumpAndSettle();
      expect(model.project.gridAxes.single.angleRad, closeTo(0, 1e-8));
      await tester.tap(find.byKey(const ValueKey('architect-command-apply')));
      await tester.pumpAndSettle();
      final rotated = model.project.gridAxes.single;
      expect(rotated.angleRad * 180 / math.pi, closeTo(37.5, 1e-8));
      expect(rotated.length, closeTo(selected.length, 1e-8));
      expect((rotated.start + rotated.end) / 2, const Offset(0, 1));
      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.gridAxes.single.start, selected.start);
      menu = await selection.holdMenu(tester, const Offset(0, 1));
      menu.onActionSelected(ArchitectRadialAction.offset);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final axisMode in [false, true]) {
    testWidgets(
      'Moving through ${axisMode ? 'Axes' : 'Select'} shows and commits the core snap',
      (tester) async {
        final model = editing.seeded(
          const ArchitectStorey(
            id: 's',
            name: 'Floor',
            walls: [
              ArchitectWall(
                id: 'w',
                startPoint: Offset(-4, 0),
                endPoint: Offset(4, 0),
              ),
            ],
          ),
          axes: [selected],
        );
        addTearDown(model.dispose);
        await workspace.open(tester, model);
        if (axisMode) {
          await editing.selectTool(tester, 'axis');
        } else {
          await selection.selectTool(tester);
        }
        await workspace.wallTap(tester, const Offset(0, 1));
        if (!axisMode) {
          final menu = await selection.holdMenu(tester, const Offset(0, 1));
          menu.onActionSelected(ArchitectRadialAction.move);
          await tester.pumpAndSettle();
          await workspace.wallTap(tester, const Offset(0, 1));
          await tester.pump();
          await workspace.wallTap(tester, const Offset(.2, .06));
          await tester.pump();
          final preview = workspace.overlay(tester);
          expect(preview.project.gridAxes.single.start.dy, closeTo(0, 1e-8));
          expect(preview.magneticGuides, isNotEmpty);
          expect(preview.activeSnapLabel, 'Nearest');
          await tester.tap(
            find.byKey(const ValueKey('architect-command-apply')),
          );
          await tester.pumpAndSettle();
        } else {
          final gesture = await tester.startGesture(
            workspace.screen(tester, const Offset(0, 1)),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await gesture.moveTo(workspace.screen(tester, const Offset(.2, .06)));
          await tester.pump();
          final preview = workspace.overlay(tester);
          expect(preview.project.gridAxes.single.start.dy, closeTo(0, 1e-8));
          expect(preview.magneticGuides, isNotEmpty);
          expect(preview.activeSnapLabel, 'Center');
          await gesture.up();
          await tester.pumpAndSettle();
        }
        expect(model.project.gridAxes.single.start.dy, closeTo(0, 1e-8));
        expect(model.undoCount, 1);
        model.undo();
        await tester.pumpAndSettle();
        expect(model.project.gridAxes.single.start, selected.start);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final language in ['bg', 'en']) {
    testWidgets('Phone $language axis readouts and six menu actions fit', (
      tester,
    ) async {
      final axes = [
        for (final entry in [('a', -3.0), ('b', 0.0), ('c', 2.0)])
          StructuralGridAxis(
            id: entry.$1,
            name: entry.$1.toUpperCase(),
            start: Offset(entry.$2, -4),
            end: Offset(entry.$2, 4),
          ),
      ];
      final model = editing.seeded(
        const ArchitectStorey(id: 's', name: 'Floor'),
        axes: axes,
      );
      addTearDown(model.dispose);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundaryKey = GlobalKey();
      final capture =
          Platform.environment['UPDATE_ARCHITECT_AXIS_PREVIEW'] == 'true';
      if (capture) {
        await tester.runAsync(() async {
          await (FontLoader('Roboto')..addFont(
                File(
                  'C:/Windows/Fonts/arial.ttf',
                ).readAsBytes().then(ByteData.sublistView),
              ))
              .load();
          await (FontLoader('MaterialIcons')
                ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
              .load();
        });
      }
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RepaintBoundary(
            key: boundaryKey,
            child: ArchitectWorkspaceScreen(commandController: model),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await selection.selectTool(tester);
      await workspace.wallTap(tester, Offset.zero);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedAxisId, 'b');
      final neighbors = ArchitectAxisGeometry.neighbors(
        workspace.overlay(tester).project.gridAxes[1],
        workspace.overlay(tester).project.gridAxes,
      );
      expect(neighbors.map((e) => e.distance.abs()).toSet(), {2, 3});
      Future<void> captureImage(String name) async {
        if (!capture || language != 'bg') return;
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            'docs/images/$name.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await captureImage('architect_axis_distances_phone');
      final menu = await selection.holdMenu(tester, Offset.zero);
      expect(menu.items, hasLength(6));
      final titleFinder = find.byKey(const ValueKey('architect-radial-title'));
      final badge = titleFinder.evaluate().isNotEmpty
          ? tester.getRect(titleFinder)
          : null;
      final rects = <Rect>[];
      for (final item in menu.items) {
        final finder = find.byKey(ValueKey('architect-radial-${item.action.name}'));
        if (finder.evaluate().isEmpty) continue;
        final button = tester.getRect(finder);
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(360));
        if (badge != null) {
          expect(badge.overlaps(button), isFalse);
        }
        expect(
          rects.any((r) => (r.center - button.center).distance < 52),
          isFalse,
        );
        rects.add(button);
      }
      await captureImage('architect_axis_menu_phone');
      expect(tester.takeException(), isNull);
    });
  }

  test('Normal axis drag locks strictly perpendicular and respects alignExtents toggles', () {
    const a1 = StructuralGridAxis(
      id: 'a1',
      name: '1',
      start: Offset(0, -4),
      end: Offset(0, 4),
    );
    const a2 = StructuralGridAxis(
      id: 'a2',
      name: '2',
      start: Offset(3, -4),
      end: Offset(3, 4),
    );
    const a3 = StructuralGridAxis(
      id: 'a3',
      name: '3',
      start: Offset(6, -2),
      end: Offset(6, 2),
      alignExtents: false,
    );
    var project = ArchitectProject.starter(name: 'Test', axesX: 0, axesY: 0)
        .copyWithGridAxes([a1, a2, a3]);
    final tool = ArchitectGridAxisTool();
    addTearDown(tool.dispose);

    // 1. Diagonal pointer move translates only perpendicular to axis (x only).
    tool.startMoving(a1, const Offset(0, 0));
    tool.updateMoving(const Offset(1.5, 2.5), project.gridAxes, 100, magnetic: false);
    final moved = tool.commitMoving(project, false)!;
    final m1 = moved.gridAxes.firstWhere((a) => a.id == 'a1');
    expect(m1.start, const Offset(1.5, -4));
    expect(m1.end, const Offset(1.5, 4));

    // 2. Per-axis alignExtents: false prevents a3 from stretching with a1.
    tool.startHandleDrag(m1, true);
    tool.updateHandleDrag(const Offset(1.5, -8), moved.gridAxes, 100);
    final stretched = tool.commitHandleDrag(moved, false)!;
    expect(stretched.gridAxes.firstWhere((a) => a.id == 'a2').start.dy, -8);
    expect(stretched.gridAxes.firstWhere((a) => a.id == 'a3').start.dy, -2);

    // 3. Global autoAlignExtents: false prevents a2 from stretching with a1.
    tool.setAutoAlignExtents(false);
    final s1 = stretched.gridAxes.firstWhere((a) => a.id == 'a1');
    tool.startHandleDrag(s1, true);
    tool.updateHandleDrag(const Offset(1.5, -10), stretched.gridAxes, 100);
    final stretchedNoAlign = tool.commitHandleDrag(stretched, false)!;
    expect(stretchedNoAlign.gridAxes.firstWhere((a) => a.id == 'a1').start.dy, -10);
    expect(stretchedNoAlign.gridAxes.firstWhere((a) => a.id == 'a2').start.dy, -8);
  });

  test('Drafting axis is unconstrained and formats signed degrees from 0', () {
    expect(ArchitectGridAxisPainterHelper.formatSignedDegrees(const Offset(5, 0)), '0°');
    expect(ArchitectGridAxisPainterHelper.formatSignedDegrees(const Offset(1, 1)), '+45°');
    expect(ArchitectGridAxisPainterHelper.formatSignedDegrees(const Offset(1, -1)), '-45°');
    expect(ArchitectGridAxisPainterHelper.formatSignedDegrees(const Offset(0, 5)), '+90°');
    expect(ArchitectGridAxisPainterHelper.formatSignedDegrees(const Offset(0, -5)), '-90°');
    expect(ArchitectGridAxisPainterHelper.formatSignedDegrees(const Offset(-5, 0)), '180°');

    const existing = StructuralGridAxis(
      id: 'a1',
      name: '1',
      start: Offset(0, -10),
      end: Offset(0, 10),
    );
    final project = ArchitectProject.starter(name: 'Test', axesX: 0, axesY: 0)
        .copyWithGridAxes([existing]);
    final tool = ArchitectGridAxisTool();
    addTearDown(tool.dispose);

    tool.startDrafting(const Offset(4, -2));
    tool.updateDrafting(const Offset(4, 3), project, 50, magnetic: false);
    expect(tool.draftStart, const Offset(4, -2));
    expect(tool.draftEnd, const Offset(4, 3));
    final (_, created) = tool.commitDrafting(project: project, isBulgarian: false)!;
    expect(created.start, const Offset(4, -2));
    expect(created.end, const Offset(4, 3));
  });

  testWidgets('Selectable axis distance badge opens modal dialog and updates spacing', (
    tester,
  ) async {
    const a1 = StructuralGridAxis(
      id: 'a1',
      name: '1',
      start: Offset(0, -4),
      end: Offset(0, 4),
    );
    const a2 = StructuralGridAxis(
      id: 'a2',
      name: '2',
      start: Offset(3, -4),
      end: Offset(3, 4),
    );
    final model = editing.seeded(
      const ArchitectStorey(id: 's', name: 'Floor'),
      axes: const [a1, a2],
    );
    addTearDown(model.dispose);
    await workspace.open(tester, model);
    await selection.selectTool(tester);
    await workspace.wallTap(tester, const Offset(0, 0));
    await tester.pumpAndSettle();

    final badge = find.byKey(const ValueKey('axis-distance-a2'));
    expect(badge, findsOneWidget);
    await tester.tap(badge);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wall-length-input')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('wall-key-5')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('wall-end')));
    await tester.pumpAndSettle();

    final moved = model.project.gridAxes.firstWhere((a) => a.id == 'a1');
    expect(moved.start.dx, closeTo(-2, 1e-6));
    expect(model.undoCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('New parallel axis shows align confirmation and honors Keep vs Align', (
    tester,
  ) async {
    const existing = StructuralGridAxis(
      id: 'a1',
      name: '1',
      start: Offset(0, -4),
      end: Offset(0, 4),
    );
    final model = editing.seeded(
      const ArchitectStorey(id: 's', name: 'Floor'),
      axes: const [existing],
    );
    addTearDown(model.dispose);
    await workspace.open(tester, model);
    await editing.selectTool(tester, 'axis');

    // Draw a shorter parallel axis at x = 3 from y = -1 to y = 1.
    await workspace.wallTap(tester, const Offset(3, -1));
    await workspace.wallTap(tester, const Offset(3, 1));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('architect-axis-align-confirm')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('architect-axis-align-confirm')));
    await tester.pumpAndSettle();

    final second = model.project.gridAxes.firstWhere((a) => a.id != 'a1');
    expect(second.start.dy, closeTo(-4, 1e-6));
    expect(second.end.dy, closeTo(4, 1e-6));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Axis offset uses the unified wall-style modal, previews both sides, and supports Copy on/off',
    (tester) async {
      final model = editing.seeded(
        const ArchitectStorey(id: 's', name: 'Floor'),
        axes: [selected],
      );
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      workspace.camera(tester).fit(const Rect.fromLTRB(-6, -6, 6, 8));
      await tester.pumpAndSettle();

      // 1. Copy enabled (default): creates a parallel copy on the picked side.
      final menu = await selection.holdMenu(tester, const Offset(0, 1));
      menu.onActionSelected(ArchitectRadialAction.offset);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('architect-offset-copy')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('architect-offset-by-line')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('architect-offset-key-3')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('architect-offset-start')));
      await tester.pumpAndSettle();

      final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
      await mouse.addPointer(
        location: workspace.screen(tester, const Offset(0, 3)),
      );
      await mouse.moveTo(workspace.screen(tester, const Offset(0, 3)));
      await tester.pump();
      expect(workspace.overlay(tester).project.gridAxes, hasLength(2));
      expect(
        workspace.overlay(tester).project.gridAxes.last.start.dy,
        closeTo(4.0, 1e-6),
      );

      await mouse.moveTo(workspace.screen(tester, const Offset(0, -2)));
      await tester.pump();
      expect(
        workspace.overlay(tester).project.gridAxes.any(
          (a) => (a.start.dy - -2.0).abs() < 1e-6,
        ),
        isTrue,
      );
      await mouse.removePointer();

      await tester.tapAt(workspace.screen(tester, const Offset(0, -2)));
      await tester.pumpAndSettle();
      await editing.acceptGeometryCommand(tester);

      // No secondary Keep/Delete dialog appears.
      expect(find.byType(AlertDialog), findsNothing);
      expect(model.project.gridAxes, hasLength(2));
      expect(
        model.project.gridAxes.any((a) => (a.start.dy - -2.0).abs() < 1e-6),
        isTrue,
      );
      expect(model.undoCount, 1);

      model.undo();
      await tester.pumpAndSettle();
      expect(model.project.gridAxes, hasLength(1));

      // 2. Copy unchecked: moves the original axis without duplicating.
      final menu2 = await selection.holdMenu(tester, const Offset(0, 1));
      menu2.onActionSelected(ArchitectRadialAction.offset);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-offset-key-2')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('architect-offset-copy')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('architect-offset-start')));
      await tester.pumpAndSettle();

      await tester.tapAt(workspace.screen(tester, const Offset(0, 3)));
      await tester.pumpAndSettle();
      await editing.acceptGeometryCommand(tester);

      expect(model.project.gridAxes, hasLength(1));
      expect(model.project.gridAxes.single.start.dy, closeTo(3.0, 1e-6));
      expect(tester.takeException(), isNull);
    },
  );
}
