import 'architect_projection_test_helper.dart' as projection;
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/models/architect_view_drawing.dart';
import 'package:kotoview/src/features/architect/rendering/architect_elements_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_path_solid.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/screens/architect_workspace_screen.dart';
import 'package:kotoview/src/features/architect/services/architect_building_elevation.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_workspace_view_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_editor.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'architect_elevation_test.dart' as fixture;
import 'architect_elevation_ui_test.dart' as qa;
import 'architect_tool_test_helper.dart' as tools;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectProject project() => fixture.elevationProject().copyWith(
  sections: const [
    ArchitectSection(id: 'cut', start: Offset(-1, 2), end: Offset(9, 2)),
  ],
);

Future<void> select(WidgetTester tester, String type, String id) async {
  await tester.tap(find.byKey(ValueKey('architect-view-$type')));
  await projection.settleProjection(tester);
  await tester.tap(
    find.byWidgetPredicate(
      (w) => w is CheckedPopupMenuItem<String> && w.value == id,
    ),
  );
  await projection.settleProjection(tester);
}

void main() {
  setUpAll(() async {
    await qa.loadQaFonts();
    final file = File('C:/Windows/Fonts/arial.ttf');
    if (file.existsSync()) {
      await (FontLoader('Roboto')..addFont(
            Future.value(ByteData.sublistView(file.readAsBytesSync())),
          ))
          .load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('hatch Move snaps its edge to a facade window sill', (
    tester,
  ) async {
    final initial = project();
    final facade = initial.elevations.single;
    final geometry = ArchitectBuildingElevation.build(initial, facade);
    final opening = geometry.elementPaths['w00']!.getBounds();
    final center = Offset(opening.center.dx, -.3);
    final source = ArchitectCommandController(
      initial.copyWith(
        elevations: [
          facade.copyWith(
            drawing: ArchitectViewDrawing(
              cadPrimitives: [
                ArchitectCadPrimitive(
                  id: 'hatch',
                  type: CadPrimitiveType.hatch,
                  startPoint: center - const Offset(.2, .1),
                  endPoint: center + const Offset(.2, .1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    addTearDown(source.dispose);
    await workspace.open(tester, source);
    await select(tester, 'elevation', facade.id);
    await tools.choose(tester, Icons.near_me_outlined);
    await tester.pumpAndSettle();
    await workspace.wallTap(tester, center);
    await tools.selectionAction(tester, 'architect-selection-move');
    final drag = workspace.overlay(tester).dragController!;
    expect(drag.isPickingBasePoint, isTrue);
    await workspace.wallTap(tester, const Offset(2, -2));
    expect(drag.basePointModel, isNotNull);
    final base = drag.basePointModel!;
    final verticalDelta = -opening.top - (center.dy - .1);
    final gap = 5 / workspace.camera(tester).scale;
    await workspace.wallTap(tester, base + Offset(0, verticalDelta + gap));
    final preview = workspace
        .overlay(tester)
        .project
        .activeStorey
        .cadPrimitives
        .single;
    expect(preview.startPoint.dy, closeTo(-opening.top, 1e-6));
    expect(drag.deltaModel!.dx, closeTo(0, 1e-6));
    final old = source.project;
    await tester.tap(find.byKey(const ValueKey('architect-command-apply')));
    await projection.settleProjection(tester);
    expect(
      source.project.elevations.single.drawing.cadPrimitives.single.toJson(),
      preview.toJson(),
    );
    source.undo();
    expect(source.project, same(old));
  });

  testWidgets('facade multileader previews immediately after the first tap', (
    tester,
  ) async {
    final model = ArchitectCommandController(project());
    addTearDown(model.dispose);
    await workspace.open(tester, model);
    await select(tester, 'elevation', fixture.facade.id);
    await tools.chooseCategory(tester, ArchitectToolCategory.annotations);
    await tester.tap(find.byKey(const ValueKey('architect-tool-leader')));
    await tester.pumpAndSettle();
    await workspace.wallTap(tester, const Offset(-1, -1.5));

    final painter = workspace.overlay(tester);
    expect(painter.activeDraftStart, isNotNull);
    final canvas = ArchitectVectorCanvas();
    painter.paint(canvas, workspace.camera(tester).size);
    final strokes = canvas.operations
        .whereType<ArchitectVectorPath>()
        .where((path) => path.sources.contains('leader-preview'))
        .toList();
    expect(strokes, isNotEmpty);
    expect(strokes.every((path) => path.color.a < 1), isTrue);
    expect(model.project.elevations.single.drawing.annotations, isEmpty);

    await workspace.wallTap(tester, const Offset(.5, -2));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(workspace.overlay(tester).activeDraftStart, isNull);
    expect(model.undoCount, 0);
  });

  testWidgets('a facade mask takes priority and exposes standard commands', (
    tester,
  ) async {
    final source = ArchitectCommandController(project());
    addTearDown(source.dispose);
    final view = ArchitectWorkspaceViewController(source);
    addTearDown(view.dispose);
    view.select(ArchitectWorkspaceView.elevation, fixture.facade.id);
    view.execute(
      PlaceArchitectCadPrimitive(
        storeyId: view.project.activeStoreyId,
        primitive: const ArchitectCadPrimitive(
          id: 'mask',
          type: CadPrimitiveType.mask,
          startPoint: Offset(-3.3, -2.5),
          endPoint: Offset(-1.6, -.7),
          polygon: [
            Offset(-3.3, -2.5),
            Offset(-1.6, -2.5),
            Offset(-1.6, -.7),
            Offset(-3.3, -.7),
          ],
        ),
      ),
    );
    await workspace.open(tester, source);
    await select(tester, 'elevation', fixture.facade.id);
    await tester.tapAt(
      workspace.screen(tester, const Offset(-2.4, -1.6)),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(workspace.overlay(tester).selectedElementIds, {'mask'});
    final menu = find.byType(ArchitectRadialMenu);
    expect(menu, findsOneWidget);
    tester.widget<ArchitectRadialMenu>(menu).onDismiss();
    await tester.pumpAndSettle();
    final properties = find.byKey(
      const ValueKey('architect-selection-properties'),
    );
    await tester.ensureVisible(properties);
    await tester.tap(properties);
    await tester.pumpAndSettle();
    final border = find.byKey(const ValueKey('architect-property-mask-border'));
    await tester.ensureVisible(border);
    await tester.tap(border);
    await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
    await projection.settleProjection(tester);
    expect(
      source.project.elevations.single.drawing.cadPrimitives.single.maskBorder,
      true,
    );
    source.undo();
    expect(
      source.project.elevations.single.drawing.cadPrimitives.single.maskBorder,
      isNot(true),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a facade level snaps its witness to a visible inner window frame',
    (tester) async {
      final initial = project();
      final facade = initial.elevations.single;
      final geometry = ArchitectBuildingElevation.build(initial, facade);
      final opening = geometry.elementPaths['w00']!.getBounds();
      final station = opening.left + opening.width * .24;
      final frameHeights = <double>[];
      for (final face in geometry.faces) {
        for (final ring in ArchitectPathSolid.contours(
          face,
          preserveShortEdges: true,
        )) {
          for (var i = 0; i < ring.length; i++) {
            final a = ring[i], b = ring[(i + 1) % ring.length];
            if ((a.dy - b.dy).abs() < 1e-6 &&
                a.dy > opening.top + .01 &&
                a.dy < opening.bottom - .01 &&
                (a.dx - station) * (b.dx - station) < 0) {
              frameHeights.add(a.dy);
            }
          }
        }
      }
      expect(frameHeights, isNotEmpty);
      frameHeights.sort();
      final frame = frameHeights.last;
      final mark = ArchitectElevationMarker(
        id: 'window-level',
        position: Offset(opening.left - .55, -frame + .35),
        leaderAnchor: Offset(station, -frame + .35),
        elevation: frame - .35,
      );
      final source = ArchitectCommandController(
        initial.copyWith(
          elevations: [
            facade.copyWith(
              drawing: ArchitectViewDrawing(elevationMarkers: [mark]),
            ),
          ],
        ),
      );
      addTearDown(source.dispose);
      await workspace.open(tester, source);
      await select(tester, 'elevation', facade.id);
      await tools.choose(tester, Icons.near_me_outlined);
      await tester.pumpAndSettle();
      await workspace.wallTap(tester, mark.position);
      await projection.settleProjection(tester);

      final raw = Offset(
        mark.position.dx,
        -frame + .6 / workspace.camera(tester).scale,
      );
      final drag = await tester.startGesture(
        workspace.screen(tester, mark.position),
      );
      await drag.moveTo(workspace.screen(tester, raw));
      await tester.pump();
      expect(
        workspace
            .overlay(tester)
            .project
            .activeStorey
            .elevationMarkers
            .single
            .elevation,
        closeTo(frame, 1e-6),
      );
      expect(
        source.project.elevations.single.drawing.elevationMarkers.single,
        mark,
      );
      await drag.up();
      await projection.settleProjection(tester);
      final moved =
          source.project.elevations.single.drawing.elevationMarkers.single;
      expect(moved.elevation, closeTo(frame, 1e-6));
      expect(moved.position.dx, mark.position.dx);
      expect(moved.leaderAnchor, Offset(station, -frame));
      expect(source.undoCount, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (kind, viewId, geometryId) in [
    ('elevation', fixture.facade.id, 'w00'),
    ('section', 'cut', 'left0'),
  ]) {
    testWidgets('a $kind level keeps its snapped point and placed label', (
      tester,
    ) async {
      final source = ArchitectCommandController(project());
      addTearDown(source.dispose);
      await workspace.open(tester, source);
      await select(tester, kind, viewId);
      final editor = tester.widget<ArchitectProjectionEditor>(
        find.byType(ArchitectProjectionEditor),
      );
      final vertex = editor.paths[geometryId]!
          .computeMetrics()
          .first
          .getTangentForOffset(0)!
          .position;
      final anchor = Offset(vertex.dx, -vertex.dy);
      final label = anchor + Offset(anchor.dx > 0 ? -2 : 2, -.6);
      final scale = workspace.camera(tester).scale;
      final snapProbe = anchor + const Offset(4, 4) / scale;
      await tools.choose(tester, Icons.change_history_rounded);
      await tester.pumpAndSettle();
      final symbol = kind == 'elevation'
          ? ArchitectLevelSymbol.elevationVertical
          : ArchitectLevelSymbol.elevationVerticalFilled;
      final symbolButton = find.byKey(
        ValueKey('architect-level-symbol-${symbol.name}'),
      );
      await tester.ensureVisible(symbolButton);
      await tester.tap(symbolButton);
      await tester.pump();

      ArchitectViewDrawing drawing() {
        if (kind == 'elevation') {
          return source.project.elevations.single.drawing;
        }
        final section = source.project.sections.single;
        return section.drawing.reflectedHorizontally(section.length);
      }

      await workspace.wallTap(tester, snapProbe);
      expect(drawing().elevationMarkers, isEmpty);
      await workspace.wallTap(tester, label);
      await projection.settleProjection(tester);
      final placed = drawing().elevationMarkers.single;
      expect(placed.symbol, symbol);
      expect((placed.leaderAnchor! - anchor).distance, lessThan(.002));
      expect(placed.position.dx, closeTo(label.dx, .002));
      expect(placed.position.dy, placed.leaderAnchor!.dy);
      expect(placed.elevation, closeTo(-anchor.dy, .002));
      expect(
        ArchitectElevationMarker.fromJson(placed.toJson()).leaderAnchor,
        placed.leaderAnchor,
      );
      final legacy = ArchitectElevationMarker.fromJson({
        ...placed.toJson(),
        'position': {'x': placed.position.dx, 'y': label.dy},
      });
      expect(legacy.position, placed.position);
      final inline = ArchitectElevationMarker(
        id: 'inline',
        position: placed.leaderAnchor!,
        elevation: placed.elevation,
      );
      final offset = inline.moveInProjection(0, dx: 1);
      expect(offset.leaderAnchor, inline.position);
      expect(offset.elevation, inline.elevation);

      final canvas = ArchitectVectorCanvas();
      ArchitectElementsPainterHelper.drawElevationMarkers(
        canvas: canvas,
        storey: source.project.activeStorey.copyWith(
          elevationMarkers: [legacy],
        ),
        zoomScale: scale,
      );
      final dashed = canvas.operations
          .whereType<ArchitectVectorPath>()
          .singleWhere((path) => path.lineType == 'DASHED');
      expect(dashed.dashPattern, [9 / scale, 5 / scale]);
      final expectedBounds = Rect.fromPoints(
        placed.leaderAnchor!,
        placed.position,
      );
      expect(
        (dashed.path.getBounds().topLeft - expectedBounds.topLeft).distance,
        lessThan(1e-5),
      );
      expect(
        (dashed.path.getBounds().bottomRight - expectedBounds.bottomRight)
            .distance,
        lessThan(1e-5),
      );

      await tools.choose(tester, Icons.near_me_outlined);
      await tester.pumpAndSettle();
      await workspace.wallTap(tester, placed.position);
      await tester.pumpAndSettle();
      expect(workspace.overlay(tester).selectedElementIds, {placed.id});

      await tools.setMagnetic(tester, false);
      final undoBeforeMove = source.undoCount;
      final originalCamera = workspace.camera(tester).translation;
      const moveDelta = Offset(.45, -.25);
      await tools.selectionAction(tester, 'architect-selection-move');
      final moveHud = find.byKey(
        const ValueKey('architect-projection-level-move'),
      );
      expect(moveHud, findsOneWidget);
      expect(workspace.overlay(tester).dragController!.isActive, isFalse);
      final moveGesture = await tester.startGesture(
        workspace.screen(tester, placed.position),
        kind: PointerDeviceKind.touch,
      );
      await moveGesture.moveTo(
        workspace.screen(tester, placed.position + moveDelta),
      );
      await tester.pump();
      final movePreview = workspace
          .overlay(tester)
          .project
          .activeStorey
          .elevationMarkers
          .single;
      expect(
        (movePreview.position - placed.position - moveDelta).distance,
        lessThan(.002),
      );
      expect(movePreview.elevation, closeTo(placed.elevation + .25, .002));
      expect(movePreview.leaderAnchor!.dx, placed.leaderAnchor!.dx);
      expect(movePreview.leaderAnchor!.dy, movePreview.position.dy);
      expect(drawing().elevationMarkers.single.position, placed.position);
      await moveGesture.up();
      await projection.settleProjection(tester);
      expect(find.byType(Dialog), findsNothing);
      expect(moveHud, findsNothing);
      expect(workspace.camera(tester).translation, originalCamera);
      expect(drawing().elevationMarkers.single.position, movePreview.position);
      expect(source.undoCount, undoBeforeMove + 1);
      source.undo();
      await projection.settleProjection(tester);
      expect(drawing().elevationMarkers.single.position, placed.position);

      await workspace.wallTap(tester, placed.position);
      await tester.dragFrom(
        workspace.screen(tester, placed.position),
        const Offset(.5, 0) * scale,
        kind: PointerDeviceKind.mouse,
      );
      await projection.settleProjection(tester);
      final moved = drawing().elevationMarkers.single;
      expect(moved.position.dx, closeTo(placed.position.dx + .5, .002));
      expect(moved.elevation, placed.elevation);
      expect(moved.leaderAnchor, placed.leaderAnchor);
      expect(source.undoCount, undoBeforeMove + 1);
      expect(workspace.camera(tester).translation, originalCamera);

      final gesture = await tester.startGesture(
        workspace.screen(tester, moved.position),
        kind: PointerDeviceKind.touch,
      );
      await gesture.moveTo(
        workspace.screen(tester, moved.position + const Offset(.3, -.5)),
      );
      await tester.pump();
      expect(drawing().elevationMarkers.single.position, moved.position);
      await gesture.cancel();
      await projection.settleProjection(tester);
      expect(drawing().elevationMarkers.single.position, moved.position);
      expect(source.undoCount, undoBeforeMove + 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a 2D line snaps to a visible $kind contour', (tester) async {
      final source = ArchitectCommandController(project());
      addTearDown(source.dispose);
      await workspace.open(tester, source);
      await select(tester, kind, viewId);
      final editor = tester.widget<ArchitectProjectionEditor>(
        find.byType(ArchitectProjectionEditor),
      );
      final anchor = editor.paths[geometryId]!
          .computeMetrics()
          .first
          .getTangentForOffset(0)!
          .position;
      final target = Offset(anchor.dx, -anchor.dy);
      final raw = target + const Offset(4, 4) / workspace.camera(tester).scale;
      await tools.choose(tester, Icons.timeline_rounded);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-projection-snap')),
        findsOneWidget,
      );
      await workspace.wallTap(tester, raw);
      final inward = target.dx > 0 ? -2.0 : 2.0;
      await workspace.wallTap(tester, raw + Offset(inward, -.6));
      await tester.tap(find.byKey(const ValueKey('wall-end')));
      await projection.settleProjection(tester);
      final drawing = kind == 'elevation'
          ? source.project.elevations.single.drawing
          : source.project.sections.single.drawing.reflectedHorizontally(
              source.project.sections.single.length,
            );
      expect(
        (drawing.cadPrimitives.single.startPoint - target).distance,
        lessThan(.002),
      );
      expect(tester.takeException(), isNull);
    });
  }

  test(
    'view drafting persists separately with shared history and old-file defaults',
    () {
      final source = ArchitectCommandController(project());
      final view = ArchitectWorkspaceViewController(source);
      addTearDown(source.dispose);
      addTearDown(view.dispose);
      final floors = source.project.storeys.map((s) => s.toJson()).toList();
      view.select(ArchitectWorkspaceView.elevation, fixture.facade.id);
      view.execute(
        PlaceArchitectCadPrimitive(
          storeyId: view.project.activeStoreyId,
          primitive: const ArchitectCadPrimitive(
            id: 'line',
            type: CadPrimitiveType.line,
            startPoint: Offset(1, -1),
            endPoint: Offset(3, -1),
          ),
        ),
      );
      final count = source.undoCount;
      view.select(ArchitectWorkspaceView.section, 'cut');
      expect(view.project.activeStorey.cadPrimitives, isEmpty);
      expect(source.undoCount, count);
      view.commit(
        view.project.updateActiveStorey(
          view.project.activeStorey.copyWith(
            annotations: const [
              ArchitectAnnotation(
                id: 'text',
                position: Offset(2, -2),
                text: 'Detail',
              ),
            ],
            dimensions: const [
              ArchitectDimension(
                id: 'dim',
                startPoint: Offset(0, -1),
                endPoint: Offset(4, -1),
              ),
            ],
            elevationMarkers: const [
              ArchitectElevationMarker(
                id: 'level',
                position: Offset(2, -3),
                elevation: 3,
              ),
            ],
          ),
        ),
      );
      expect(source.project.storeys.map((s) => s.toJson()).toList(), floors);
      expect(
        view.project.activeStorey.annotations.single.position,
        const Offset(2, -2),
      );
      expect(
        source.project.sections.single.drawing.annotations.single.position,
        const Offset(8, -2),
      );
      expect(
        view.project.activeStorey.dimensions.single.lineStart,
        const Offset(0, -.5),
      );
      expect(
        source.project.sections.single.drawing.dimensions.single.lineStart,
        const Offset(10, -.5),
      );
      expect(
        source.project.sections.single.reversed().reversed().drawing.toJson(),
        source.project.sections.single.drawing.toJson(),
      );
      expect(source.project.elevations.single.drawing.annotations, isEmpty);
      final restored = ArchitectProject.fromJson(
        jsonDecode(jsonEncode(source.project.toJson())),
      );
      expect(
        restored.elevations.single.drawing.cadPrimitives.single.id,
        'line',
      );
      expect(
        restored.sections.single.drawing.annotations.single.text,
        'Detail',
      );
      expect(restored.sections.single.drawing.dimensions.single.id, 'dim');
      expect(
        restored.sections.single.drawing.elevationMarkers.single.elevation,
        3,
      );
      view.undo();
      expect(view.project.activeStorey.annotations, isEmpty);
      view.redo();
      expect(view.project.activeStorey.annotations.single.text, 'Detail');
      view.select(ArchitectWorkspaceView.plan, null);
      expect(view.project.activeStorey.annotations, isEmpty);
      final old = source.project.toJson();
      (old['elevations'] as List).cast<Map>().single.remove('drawing');
      (old['sections'] as List).cast<Map>().single.remove('drawing');
      final legacy = ArchitectProject.fromJson(old);
      expect(legacy.elevations.single.drawing.cadPrimitives, isEmpty);
      expect(legacy.sections.single.drawing.annotations, isEmpty);
    },
  );

  testWidgets('new facade selected in management returns to the main canvas', (
    tester,
  ) async {
    final source = ArchitectCommandController(
      fixture.elevationProject(markers: false),
    );
    addTearDown(source.dispose);
    await workspace.open(tester, source);
    await tester.tap(find.byKey(const ValueKey('architect-view-elevation')));
    await projection.settleProjection(tester);
    await tester.tap(
      find.byKey(const ValueKey('architect-building-elevations')),
    );
    await projection.settleProjection(tester);
    await qa.tapPlan(tester, source.project, const Offset(-1, -2));
    await qa.tapPlan(tester, source.project, const Offset(9, -2));
    await qa.tapPlan(tester, source.project, const Offset(4, 0));
    expect(source.project.elevations, hasLength(1));
    await tester.pageBack();
    await projection.settleProjection(tester);
    expect(
      find.byKey(const ValueKey('architect-workspace-projection')),
      findsOneWidget,
    );
    await tools.choose(tester, Icons.timeline_rounded);
    await projection.settleProjection(tester);
    await workspace.wallTap(tester, const Offset(1, -1));
    await workspace.wallTap(tester, const Offset(4, -1));
    await tester.tap(find.byKey(const ValueKey('wall-end')));
    await projection.settleProjection(tester);
    expect(
      source.project.elevations.single.drawing.cadPrimitives,
      hasLength(1),
    );
    expect(source.project.activeStorey.cadPrimitives, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final type in ['elevation', 'section']) {
    for (final entry in {
      'rect': Icons.crop_square_rounded,
      'circle': Icons.radio_button_unchecked_rounded,
      'dimension': Icons.straighten_rounded,
      'measure': Icons.square_foot_rounded,
    }.entries) {
      testWidgets('${entry.key} works on the main $type canvas', (
        tester,
      ) async {
        final source = ArchitectCommandController(project());
        addTearDown(source.dispose);
        await workspace.open(tester, source);
        await select(
          tester,
          type,
          type == 'elevation' ? fixture.facade.id : 'cut',
        );
        await tools.choose(tester, entry.value);
        await projection.settleProjection(tester);
        await workspace.wallTap(tester, const Offset(1, -1));
        await workspace.wallTap(tester, const Offset(4, -2));
        if (entry.key == 'circle' || entry.key == 'rect') {
          await tester.tap(find.byKey(const ValueKey('shape-save')));
          await projection.settleProjection(tester);
        } else if (entry.key == 'dimension') {
          await tester.tap(
            find.byKey(const ValueKey('architect-dimension-confirm')),
          );
          await projection.settleProjection(tester);
        }
        final drawing = type == 'elevation'
            ? source.project.elevations.single.drawing
            : source.project.sections.single.drawing;
        if (entry.key == 'dimension') {
          expect(drawing.dimensions, hasLength(1));
        } else if (entry.key == 'measure') {
          expect(source.canUndo, isFalse);
        } else {
          expect(drawing.cadPrimitives, hasLength(1));
        }
        expect(source.project.activeStorey.dimensions, isEmpty);
        expect(source.project.activeStorey.cadPrimitives, isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final locale in ['bg', 'en']) {
    testWidgets(
      'phone dropdowns, drawing, text, levels and view cameras ($locale)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final source = ArchitectCommandController(project());
        addTearDown(source.dispose);
        final capture = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            theme: ThemeData(fontFamily: 'TestReadable', useMaterial3: true),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RepaintBoundary(
              key: capture,
              child: ArchitectWorkspaceScreen(commandController: source),
            ),
          ),
        );
        await projection.settleProjection(tester);
        await select(tester, 'plan', 's1');
        expect(source.project.activeStoreyId, 's1');
        final undo = source.undoCount;
        await select(tester, 'elevation', fixture.facade.id);
        expect(source.undoCount, undo);
        expect(
          find.byKey(const ValueKey('architect-workspace-projection')),
          findsOneWidget,
        );
        await tools.choose(tester, Icons.timeline_rounded);
        await projection.settleProjection(tester);
        await workspace.wallTap(tester, const Offset(1, -1));
        await workspace.wallTap(tester, const Offset(4, -1));
        await tester.tap(find.byKey(const ValueKey('wall-end')));
        await projection.settleProjection(tester);
        expect(
          source.project.elevations.single.drawing.cadPrimitives,
          hasLength(1),
        );
        final camera = workspace.camera(tester);
        camera.navigate(
          previousFocal: camera.size.center(Offset.zero),
          focal: camera.size.center(Offset.zero),
          scaleFactor: 1.15,
        );
        camera.panBy(const Offset(12, -18));
        await tester.pump();
        final savedScale = camera.scale, savedTranslation = camera.translation;
        await select(tester, 'section', 'cut');
        await tools.choose(tester, Icons.title_rounded);
        await projection.settleProjection(tester);
        await workspace.wallTap(tester, const Offset(2, -2));
        await projection.settleProjection(tester);
        await tester.enterText(find.byType(TextField), 'Detail A');
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(FilledButton),
          ),
        );
        await projection.settleProjection(tester);
        expect(
          source.project.sections.single.drawing.annotations.single.text,
          'Detail A',
        );
        await tools.choose(tester, Icons.change_history_rounded);
        await projection.settleProjection(tester);
        final snap = find.byKey(const ValueKey('architect-projection-snap'));
        await tester.tap(snap);
        await tester.pump();
        await workspace.wallTap(tester, const Offset(4, -3));
        await workspace.wallTap(tester, const Offset(4.5, -3));
        expect(
          source
              .project
              .sections
              .single
              .drawing
              .elevationMarkers
              .single
              .elevation,
          3,
        );
        expect(source.project.activeStorey.annotations, isEmpty);
        expect(source.project.elevations.single.drawing.annotations, isEmpty);
        await tester.tap(find.byKey(const ValueKey('architect-undo')));
        await projection.settleProjection(tester);
        expect(
          source.project.sections.single.drawing.elevationMarkers,
          isEmpty,
        );
        await tester.tap(find.byKey(const ValueKey('architect-redo')));
        await projection.settleProjection(tester);
        expect(
          source.project.sections.single.drawing.elevationMarkers,
          hasLength(1),
        );
        await select(tester, 'elevation', fixture.facade.id);
        expect(camera.scale, closeTo(savedScale, 1e-8));
        expect(
          (camera.translation - savedTranslation).distance,
          lessThan(1e-8),
        );
        expect(
          workspace.overlay(tester).project.activeStorey.cadPrimitives,
          hasLength(1),
        );
        await tester.tap(find.byKey(const ValueKey('architect-tool-category')));
        await projection.settleProjection(tester);
        expect(
          find.byKey(const ValueKey('architect-category-build')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-category-drawing')),
          findsOneWidget,
        );
        await tester.tapAt(const Offset(10, 90));
        await projection.settleProjection(tester);
        if (const bool.fromEnvironment('WORKSPACE_VIEWS_QA_CAPTURE')) {
          await tester.runAsync(() async {
            final boundary =
                capture.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File(
              'build/architect-workspace-views-qa/facade-$locale.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
