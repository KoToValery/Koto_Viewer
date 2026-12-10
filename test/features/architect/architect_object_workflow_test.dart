import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/components/definitions/furniture_components.dart';
import 'package:kotoview/src/features/architect/components/definitions/service_components.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/models/architect_zone.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/rendering/architect_component_opening_painter.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/screens/architect_workspace_screen.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_component_placement.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_rotation.dart';
import 'package:kotoview/src/features/architect/services/component_library_service.dart';
import 'package:kotoview/src/features/architect/widgets/architect_component_library_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_palette.dart';

import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tools;
import 'architect_workspace_interaction_test.dart' as workspace;

final bed = FurnitureBedDouble();
final originalObject = ArchitectComponentInstance(
  id: 'object',
  definitionId: bed.id,
  position: const Offset(-.8, -1),
  parameters: bed.defaultParameters,
  label: 'A-12',
  elevationOffset: .08,
  rotation: math.pi / 12,
);

ArchitectCommandController model({bool object = false, bool locked = false}) =>
    editing.seeded(
      ArchitectStorey(
        id: 's',
        name: '',
        components: [if (object) originalObject.copyWith(isLocked: locked)],
      ),
    );

Future<void> open(
  WidgetTester tester,
  ArchitectCommandController commands, {
  String language = 'en',
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('object-review'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: brightness, fontFamily: 'ArchitectNoto'),
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ArchitectWorkspaceScreen(commandController: commands),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, ArchitectTool tool) async {
  tester
      .widget<ArchitectToolPalette>(find.byType(ArchitectToolPalette))
      .onToolChanged(tool);
  await tester.pumpAndSettle();
}

Future<void> capture(WidgetTester tester, String name) async {
  if (Platform.environment['OBJECT_REVIEW_IMAGES'] != '1') return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('object-review')),
    );
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/object_review').createSync(recursive: true);
    File(
      'build/object_review/$name.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

class OpeningCanvas implements Canvas {
  int lines = 0, clips = 0;
  @override
  void clipPath(Path path, {bool doAntiAlias = true}) => clips++;
  @override
  void drawLine(Offset a, Offset b, Paint p) => lines++;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  const room = ArchitectZone(
    id: 'room',
    name: 'Room',
    category: ArchitectZoneCategory.living,
    polygon: [Offset(-2, -2), Offset(2, -2), Offset(2, 2), Offset(-2, 2)],
  );
  final vent = ServiceComponentDefinition(ServiceComponentKind.ventSingle);

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ComponentLibraryService.instance.init();
    for (final family in ['Roboto', 'ArchitectNoto']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))).load();
    }
  });
  setUp(() => ComponentLibraryService.instance.setActiveDefinition(bed));

  test(
    'Wall attachment uses closest physical face and respects magnet off',
    () {
      final near = editing
          .wall('near', Offset.zero, const Offset(5, 0))
          .copyWith(referenceLine: WallReferenceLine.inner);
      final far = editing.wall('far', const Offset(0, .6), const Offset(5, .6));
      final face = near.centerStart + near.normalVector * (near.thickness / 2);
      final raw = Offset(2, face.dy + .02);
      final result = ArchitectComponentPlacement.resolve(
        raw: raw,
        definition: bed,
        walls: [far, near],
        rotation: .7,
        tolerance: .25,
        magnetic: true,
      );
      expect(result.$1, Offset(2, face.dy));
      expect(result.$2, closeTo(0, 1e-9));
      final free = ArchitectComponentPlacement.resolve(
        raw: raw,
        definition: bed,
        walls: [near],
        rotation: .7,
        tolerance: .25,
        magnetic: false,
      );
      expect(free, (raw, .7));
    },
  );

  test(
    'Opening crosses are clipped to real voids and avoid casing and pipes',
    () {
      for (final kind in ServiceComponentKind.values.where(
        (k) => k != ServiceComponentKind.fireplace,
      )) {
        final definition = ServiceComponentDefinition(kind);
        final block = definition
            .generateGeometry(definition.defaultParameters)
            .block2d;
        expect(block.openingPaths, isNotEmpty, reason: kind.name);
        final canvas = OpeningCanvas();
        ArchitectComponentOpeningPainter.draw(canvas, block, Paint());
        expect(canvas.clips, block.openingPaths.length);
        expect(canvas.lines, 2 * block.openingPaths.length);
        final vector = ArchitectVectorCanvas();
        ArchitectComponentOpeningPainter.draw(
          vector,
          block,
          Paint()..strokeWidth = .001,
        );
        expect(vector.operations.every((op) => op.clip != null), isTrue);
      }
      final definition = ServiceComponentDefinition(
        ServiceComponentKind.combinedRiser,
      );
      final block = definition
          .generateGeometry(definition.defaultParameters)
          .block2d;
      expect(
        block.openingPaths.first.contains(const Offset(-.135, .125)),
        isFalse,
      );
      expect(
        block.openingPaths.first.contains(const Offset(-.245, .125)),
        isFalse,
      );
    },
  );

  test('Object translation, duplication and rotation preserve model data', () {
    final commands = model(object: true);
    addTearDown(commands.dispose);
    final moved = MoveArchitectElements(
      storeyId: 's',
      elementIds: {'object'},
      delta: const Offset(1, 2),
    ).apply(commands.project);
    expect(
      moved.activeStorey.components.single.position,
      originalObject.position + const Offset(1, 2),
    );
    final (copied, id) = ArchitectElementTool().duplicateElementById(
      moved.activeStorey,
      'object',
      offset: const Offset(2, 0),
    );
    expect(id, isNotNull);
    expect(copied.components.length, 2);
    expect(copied.components.last.label, originalObject.label);
    expect(copied.components.last.rotation, originalObject.rotation);
    final rotated = ArchitectRotation.apply(
      copied,
      {id!},
      copied.components.last.position,
      math.pi / 2,
    );
    expect(
      rotated.components.last.rotation,
      closeTo(originalObject.rotation + math.pi / 2, 1e-9),
    );
    final locked = model(object: true, locked: true);
    addTearDown(locked.dispose);
    expect(
      MoveArchitectElement(
        storeyId: 's',
        elementId: 'object',
        delta: const Offset(1, 1),
      ).apply(locked.project),
      same(locked.project),
    );
  });

  for (final language in ['bg', 'en']) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'Phone Object placement, cancel and repeat toggle: $language $brightness',
        (tester) async {
          final commands = model(object: true);
          addTearDown(commands.dispose);
          await open(
            tester,
            commands,
            language: language,
            brightness: brightness,
          );
          await choose(tester, ArchitectTool.component);
          final button = find.byKey(const ValueKey('architect-tool-component'));
          final l = AppLocalizations.of(tester.element(button))!;
          expect(
            find.descendant(
              of: button,
              matching: find.text(l.architectToolComponent),
            ),
            findsOneWidget,
          );
          // Quick taps select/deselect without placing or staging an object.
          await workspace.wallTap(tester, const Offset(-.5, 0));
          await tester.pumpAndSettle();
          expect(workspace.overlay(tester).selectedElementId, originalObject.id);
          expect(commands.project.activeStorey.components.length, 1);
          expect(
            find.byKey(const ValueKey('architect-placement-command-overlay')),
            findsNothing,
          );
          await workspace.wallTap(tester, const Offset(.2, 1.2));
          await tester.pumpAndSettle();
          expect(workspace.overlay(tester).selectedElementId, isNull);
          expect(commands.project.activeStorey.components.length, 1);
          expect(
            find.byKey(const ValueKey('architect-placement-command-overlay')),
            findsNothing,
          );
          // Hold places via offset handle and stages the shared X/check overlay.
          final held = await tester.startGesture(
            workspace.screen(tester, const Offset(.2, 1.2)),
          );
          await tester.pump(const Duration(milliseconds: 281));
          await held.up();
          await tester.pumpAndSettle();
          expect(commands.project.activeStorey.components.length, 1);
          expect(commands.undoCount, 0);
          expect(workspace.overlay(tester).componentPreview, isNotNull);
          expect(
            find.byKey(const ValueKey('architect-draft-cancel')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey('architect-placement-command-overlay')),
            findsOneWidget,
          );
          await tester.tap(
            find.byKey(const ValueKey('architect-command-apply')),
          );
          await tester.pumpAndSettle();
          expect(commands.project.activeStorey.components.length, 2);
          expect(commands.undoCount, 1);
          expect(workspace.overlay(tester).componentPreview, isNull);
          expect(workspace.overlay(tester).selectedElementId, isNull);
          await capture(tester, 'placement_${language}_${brightness.name}');
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<ArchitectToolPalette>(find.byType(ArchitectToolPalette))
                .activeTool,
            ArchitectTool.pan,
          );
          expect(workspace.overlay(tester).componentPreview, isNull);
          expect(find.byType(ArchitectComponentLibraryDialog), findsNothing);
          // A new canvas tap after exiting no longer places an object.
          await workspace.wallTap(tester, const Offset(.2, 1.2));
          await tester.pumpAndSettle();
          expect(commands.project.activeStorey.components.length, 2);
          commands.undo();
          await tester.pumpAndSettle();
          expect(commands.project.activeStorey.components.length, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final manualSelection in [false, true]) {
    testWidgets(
      'Selected object moves directly with one Undo, manual=$manualSelection',
      (tester) async {
        final commands = model(object: true);
        addTearDown(commands.dispose);
        await open(tester, commands);
        await tools.setMagnetic(tester, false);
        if (manualSelection) await choose(tester, ArchitectTool.select);
        await workspace.wallTap(tester, const Offset(-.5, 0));
        await tester.pumpAndSettle();
        expect(workspace.overlay(tester).selectedElementId, originalObject.id);
        expect(workspace.overlay(tester).componentPreview, isNull);
        await tester.dragFrom(
          workspace.screen(tester, const Offset(-.5, 0)),
          const Offset(70, -25),
        );
        await tester.pumpAndSettle();
        final moved = commands.project.activeStorey.components.single;
        expect(moved.position, isNot(originalObject.position));
        expect(moved.rotation, originalObject.rotation);
        expect(moved.label, originalObject.label);
        expect(commands.undoCount, 1);
        commands.undo();
        await tester.pumpAndSettle();
        expect(
          commands.project.activeStorey.components.single.position,
          originalObject.position,
        );
        commands.redo();
        await tester.pumpAndSettle();
        expect(
          commands.project.activeStorey.components.single.position,
          moved.position,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Object Drag reviews a target and commits once', (tester) async {
    final commands = model(object: true);
    addTearDown(commands.dispose);
    await open(tester, commands);
    await workspace.wallTap(tester, const Offset(-.5, 0));
    await tester.pumpAndSettle();
    await tools.selectionAction(tester, 'architect-selection-move');
    expect(
      workspace.overlay(tester).dragController!.isPickingBasePoint,
      isTrue,
    );
    await capture(tester, 'drag_before_base');
    await workspace.wallTap(tester, const Offset(-.5, 0));
    await tester.pumpAndSettle();
    expect(
      workspace.overlay(tester).dragController!.isDraggingToTarget,
      isTrue,
    );
    await workspace.wallTap(tester, const Offset(-.1, .3));
    await tester.pumpAndSettle();
    expect(commands.undoCount, 0);
    expect(workspace.overlay(tester).componentPreview, isNull);
    await tester.tap(find.byKey(const ValueKey('architect-command-apply')));
    await tester.pumpAndSettle();
    expect(
      commands.project.activeStorey.components.single.position,
      isNot(originalObject.position),
    );
    expect(commands.undoCount, 1);
    commands.undo();
    await tester.pumpAndSettle();
    expect(
      commands.project.activeStorey.components.single.position,
      originalObject.position,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Object placement hold never opens editing; X exits to pan', (
    tester,
  ) async {
    final commands = model(object: true);
    addTearDown(commands.dispose);
    await open(tester, commands);
    await choose(tester, ArchitectTool.component);
    final gesture = await tester.startGesture(
      workspace.screen(tester, const Offset(-.5, 0)),
    );
    await tester.pump(const Duration(milliseconds: 750));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(ArchitectRadialMenu), findsNothing);
    expect(commands.project.activeStorey.components.length, 1);
    expect(commands.undoCount, 0);
    expect(workspace.overlay(tester).componentPreview, isNotNull);
    expect(find.byKey(const ValueKey('architect-draft-cancel')), findsNothing);
    expect(
      find.byKey(const ValueKey('architect-placement-command-overlay')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('architect-command-cancel')));
    await tester.pumpAndSettle();
    expect(workspace.overlay(tester).componentPreview, isNull);
    expect(
      find.byKey(const ValueKey('architect-placement-command-overlay')),
      findsNothing,
    );
    expect(commands.project.activeStorey.components.length, 1);
    expect(commands.undoCount, 0);
    expect(
      tester
          .widget<ArchitectToolPalette>(find.byType(ArchitectToolPalette))
          .activeTool,
      ArchitectTool.pan,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Ventilation tap offers the shared cancel and apply on a room plan',
    (tester) async {
      final commands = editing.seeded(
        const ArchitectStorey(id: 's', name: '', zones: [room]),
      );
      addTearDown(commands.dispose);
      await open(tester, commands);
      await choose(tester, ArchitectTool.services);
      ComponentLibraryService.instance.setActiveDefinition(vent);
      await tester.pumpAndSettle();
      await workspace.wallTap(tester, Offset.zero);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-placement-command-overlay')),
        findsOneWidget,
      );
      expect(commands.project.activeStorey.components, isEmpty);
      await tester.tap(find.byKey(const ValueKey('architect-command-cancel')));
      await tester.pumpAndSettle();
      expect(commands.undoCount, 0);
      expect(workspace.overlay(tester).componentPreview, isNull);

      await choose(tester, ArchitectTool.services);
      await workspace.wallTap(tester, Offset.zero);
      await tester.pumpAndSettle();
      expect(commands.project.activeStorey.components, isEmpty);
      await tester.tap(find.byKey(const ValueKey('architect-command-apply')));
      await tester.pumpAndSettle();
      final placed = commands.project.activeStorey.components.single;
      expect(placed.definitionId, vent.id);
      expect(workspace.overlay(tester).componentPreview, isNull);
      expect(commands.undoCount, 1);
      await workspace.wallTap(tester, placed.position + const Offset(0, .1));
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementId, placed.id);
      expect(
        find.byKey(const ValueKey('architect-placement-command-overlay')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Ventilation takes priority over a selected room at its stamp',
    (tester) async {
      final service = ArchitectComponentInstance(
        id: 'ventilation',
        definitionId: vent.id,
        position: const Offset(0, -.125),
        parameters: vent.defaultParameters,
      );
      final commands = editing.seeded(
        ArchitectStorey(id: 's', name: '', zones: [room], components: [service]),
      );
      addTearDown(commands.dispose);
      await open(tester, commands);
      const roomOnly = Offset(.9, .8);
      await workspace.wallTap(tester, roomOnly);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementId, room.id);
      await workspace.wallTap(tester, room.centroid);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementId, service.id);

      await workspace.wallTap(tester, roomOnly);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementId, room.id);
      final secondary = await tester.startGesture(
        workspace.screen(tester, room.centroid),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await secondary.up();
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementId, service.id);
      final radial = tester.widget<ArchitectRadialMenu>(
        find.byType(ArchitectRadialMenu),
      );
      expect(
        radial.items.map((item) => item.action),
        contains(ArchitectRadialAction.replace),
      );
      radial.onDismiss();
      await tester.pumpAndSettle();
      await choose(tester, ArchitectTool.zone);
      await workspace.wallTap(tester, roomOnly);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementId, room.id);
      await workspace.wallTap(tester, room.centroid);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementId, service.id);
      expect(commands.undoCount, 0);
    },
  );

  testWidgets(
    'A projected ventilation body is picked near its edge and replaced on its owner',
    (tester) async {
      final definition = ServiceComponentDefinition(
        ServiceComponentKind.ventSingle,
      );
      final service = ArchitectComponentInstance(
        id: 'ventilation',
        definitionId: definition.id,
        position: const Offset(-.2, -.2),
      );
      final base = model();
      final project = base.project.copyWith(
        storeys: [
          ArchitectStorey(id: 's', name: 'Lower', components: [service]),
          const ArchitectStorey(id: 'upper', name: 'Upper', elevation: 3),
        ],
        activeStoreyId: 'upper',
      );
      base.dispose();
      final commands = ArchitectCommandController(project);
      addTearDown(commands.dispose);
      await open(tester, commands);
      final point =
          workspace.screen(tester, service.position) - const Offset(0, 5);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      final secondary = await tester.startGesture(
        workspace.screen(tester, service.position + const Offset(0, .1)),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await secondary.up();
      await tester.pumpAndSettle();
      final radial = tester.widget<ArchitectRadialMenu>(
        find.byType(ArchitectRadialMenu),
      );
      expect(
        radial.items.map((item) => item.action),
        contains(ArchitectRadialAction.replace),
      );
      radial.onDismiss();
      await tester.pumpAndSettle();
      await tools.selectionAction(tester, 'architect-component-replace');
      final dialog = tester.widget<ArchitectComponentLibraryDialog>(
        find.byType(ArchitectComponentLibraryDialog),
      );
      expect(dialog.initialCategory, ArchitectComponentCategory.services);
      expect(dialog.selectedDefinitionId, definition.id);
      await tester.tap(
        find
            .byKey(const ValueKey('component-library-item-service_ventDouble'))
            .first,
      );
      await tester.pumpAndSettle();
      expect(commands.project.activeStoreyId, 'upper');
      expect(commands.project.activeStorey.components, isEmpty);
      final replacement = commands.project.storeys.first.components.single;
      expect(replacement.id, service.id);
      expect(replacement.position, service.position);
      expect(replacement.definitionId, 'service_ventDouble');
      expect(commands.undoCount, 1);
      commands.undo();
      await tester.pumpAndSettle();
      expect(
        commands.project.storeys.first.components.single.definitionId,
        definition.id,
      );
    },
  );

  testWidgets('Opening placement prompts once and its wall gap moves it', (
    tester,
  ) async {
    const wall = ArchitectWall(
      id: 'right',
      startPoint: Offset(2, -2),
      endPoint: Offset(2, 2),
      thickness: .2,
    );
    final commands = editing.seeded(
      ArchitectStorey(
        id: 's',
        name: '',
        walls: [
          wall,
          wall.copyWith(
            id: 'left',
            startPoint: const Offset(-3, -2),
            endPoint: const Offset(-3, 2),
          ),
          wall.copyWith(
            id: 'far-right',
            startPoint: const Offset(3, -2),
            endPoint: const Offset(3, 2),
          ),
        ],
      ),
    );
    addTearDown(commands.dispose);
    await open(tester, commands);
    await choose(tester, ArchitectTool.opening);
    await workspace.wallTap(tester, Offset.zero);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(commands.project.activeStorey.openings, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(commands.undoCount, 0);

    await workspace.wallTap(tester, Offset.zero);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.tap(find.byKey(const ValueKey('shape-save')));
    await tester.pumpAndSettle();
    final opening = commands.project.activeStorey.openings.single;
    expect(commands.undoCount, 1);
    await workspace.wallTap(tester, opening.centroid);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    final badge = find.byKey(
      ValueKey('wall-clearance-free-opening:${opening.id}:right'),
    );
    expect(badge, findsOneWidget);
    await tester.tap(badge);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bim-number-key-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bim-numeric-dialog-apply')), findsNothing);
    final moved = commands.project.activeStorey.openings.single;
    expect(moved.id, opening.id);
    final bounds = (Path()..addPolygon(moved.boundary, true)).getBounds();
    expect(bounds.width, closeTo(1, 1e-6));
    expect(bounds.right, closeTo(1.9, 1e-6));
    expect(badge, findsNothing);
    expect(
      find.byKey(ValueKey('wall-clearance-free-opening:${opening.id}:far-right')),
      findsNothing,
    );
    expect(commands.undoCount, 2);
    commands.undo();
    await tester.pumpAndSettle();
    expect(commands.project.activeStorey.openings.single.boundary, opening.boundary);
  });

  for (final type in [OpeningType.shaft, OpeningType.circular]) {
    testWidgets('Edit a placed ${type.name} with exact modal dimensions', (
      tester,
    ) async {
      final tool = ArchitectElementTool()..setOpeningType(type);
      addTearDown(tool.dispose);
      final (storey, opening) = tool.placeOpening(
        storey: const ArchitectStorey(id: 's', name: ''),
        p1: const Offset(-.5, -.5),
        p2: const Offset(.5, .5),
      )!;
      final commands = editing.seeded(storey);
      addTearDown(commands.dispose);
      await open(tester, commands);
      await workspace.wallTap(tester, opening.centroid);
      await tester.pumpAndSettle();
      await tools.selectionAction(tester, 'architect-selection-properties');
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.byKey(const ValueKey('shape-input-1')),
        type == OpeningType.circular ? findsNothing : findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.tap(find.byKey(const ValueKey('shape-save')));
      await tester.pumpAndSettle();
      final resized = commands.project.activeStorey.openings.single;
      expect(resized.id, opening.id);
      expect(resized.type, type);
      expect(resized.centroid.distance, lessThan(1e-8));
      final bounds = (Path()..addPolygon(resized.boundary, true)).getBounds();
      expect(bounds.width, closeTo(2, 1e-8));
      expect(
        bounds.height,
        closeTo(type == OpeningType.circular ? 2 : 1, 1e-8),
      );
      expect(commands.undoCount, 1);
      commands.undo();
      await tester.pumpAndSettle();
      expect(
        commands.project.activeStorey.openings.single.boundary,
        opening.boundary,
      );
    });
  }

  testWidgets(
    'Catalog cancel and stale replacement leave the current document intact',
    (tester) async {
      final commands = model(object: true);
      addTearDown(commands.dispose);
      await open(tester, commands);
      await workspace.wallTap(tester, const Offset(-.5, 0));
      await tester.pumpAndSettle();
      await tools.selectionAction(tester, 'architect-component-replace');
      final dialog = find.byType(ArchitectComponentLibraryDialog);
      Navigator.of(tester.element(dialog)).pop();
      await tester.pumpAndSettle();
      expect(commands.undoCount, 0);
      await tools.selectionAction(tester, 'architect-component-replace');
      final callback = tester
          .widget<ArchitectComponentLibraryDialog>(dialog)
          .onSelectComponent!;
      commands.execute(
        const MoveArchitectElement(
          storeyId: 's',
          elementId: 'object',
          delta: Offset(1, 0),
        ),
      );
      await tester.pumpAndSettle();
      final latest = commands.project;
      callback(FurnitureSofa());
      expect(commands.project, same(latest));
      expect(commands.undoCount, 1);
      Navigator.of(tester.element(dialog)).pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  for (final language in ['bg', 'en']) {
    testWidgets('Replace from catalog preserves identity and Undo: $language', (
      tester,
    ) async {
      final commands = model(object: true);
      addTearDown(commands.dispose);
      final activeId = ComponentLibraryService.instance.activeDefinition.id;
      await open(
        tester,
        commands,
        language: language,
        brightness: language == 'bg' ? Brightness.dark : Brightness.light,
      );
      await workspace.wallTap(tester, const Offset(-.5, 0));
      await tester.pumpAndSettle();
      final secondary = await tester.startGesture(
        workspace.screen(tester, const Offset(-.5, 0)),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await secondary.up();
      await tester.pumpAndSettle();
      final radial = tester.widget<ArchitectRadialMenu>(
        find.byType(ArchitectRadialMenu),
      );
      expect(
        radial.items.any((i) => i.action == ArchitectRadialAction.replace),
        isTrue,
      );
      radial.onDismiss();
      await tester.pumpAndSettle();
      // Both the context menu and the selection bar expose replacement.
      final menuItems = tester.widget<ArchitectToolPalette>(
        find.byType(ArchitectToolPalette),
      );
      expect(menuItems.activeTool, ArchitectTool.component);
      await tools.selectionAction(tester, 'architect-component-replace');
      await tester.pumpAndSettle();
      expect(find.byType(ArchitectComponentLibraryDialog), findsOneWidget);
      await capture(tester, 'library_$language');
      final category = find.byKey(const ValueKey('component-library-category'));
      final dropdown = tester
          .widget<DropdownButton<ArchitectComponentCategory>>(category);
      expect(
        dropdown.dropdownColor,
        Theme.of(tester.element(category)).colorScheme.surfaceContainerHigh,
      );
      await tester.enterText(
        find.byType(TextField).first,
        language == 'bg' ? 'Диван' : 'Sofa',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('component-library-item-furniture_sofa')),
      );
      await tester.pumpAndSettle();
      final replacement = commands.project.activeStorey.components.single;
      expect(replacement.definitionId, 'furniture_sofa');
      expect(replacement.id, originalObject.id);
      expect(replacement.position, originalObject.position);
      expect(replacement.rotation, originalObject.rotation);
      expect(replacement.elevationOffset, originalObject.elevationOffset);
      expect(replacement.label, originalObject.label);
      expect(workspace.overlay(tester).componentPreview, isNull);
      // Selecting an edit target may load its preset; replacement does not arm placement.
      expect(ComponentLibraryService.instance.activeDefinition.id, activeId);
      expect(commands.undoCount, 1);
      final saved = ArchitectProject.fromJson(commands.project.toJson());
      expect(
        saved.activeStorey.components.single.definitionId,
        replacement.definitionId,
      );
      commands.undo();
      await tester.pumpAndSettle();
      expect(
        commands.project.activeStorey.components.single.definitionId,
        bed.id,
      );
      commands.redo();
      await tester.pumpAndSettle();
      expect(
        commands.project.activeStorey.components.single.definitionId,
        replacement.definitionId,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
