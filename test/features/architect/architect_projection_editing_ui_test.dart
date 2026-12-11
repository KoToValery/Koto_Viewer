import 'architect_projection_test_helper.dart' as projection;
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/l10n_extensions.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_elevations_screen.dart';
import 'package:kotoview/src/features/architect/widgets/architect_building_sections_screen.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_editor.dart';
import 'architect_elevation_test.dart' as fixture;
import 'architect_elevation_ui_test.dart' as qa;
import 'architect_workspace_interaction_test.dart' as workspace;
import 'architect_workspace_views_test.dart' as views;
import 'architect_projection_snap_test.dart' as roof_fixture;

Future<void> enterNumber(WidgetTester tester, String value) async {
  await projection.settleProjection(tester);
  final dialog = find.byType(Dialog).last;
  for (final key in value.replaceFirst('-', '').split('')) {
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.byKey(ValueKey('wall-key-$key')),
      ),
    );
    await tester.pump();
  }
  if (value.startsWith('-')) {
    await tester.tap(find.descendant(of: dialog, matching: find.text('±')));
    await tester.pump();
  }
  await tester.tap(
    find.descendant(
      of: dialog,
      matching: find.byKey(const ValueKey('wall-end')),
    ),
  );
  await projection.settleProjection(tester);
}

void main() {
  setUpAll(qa.loadQaFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('a facade wall drags only from the armed move grip', (
    tester,
  ) async {
    await qa.phone(tester);
    final source = ArchitectCommandController(fixture.elevationProject());
    addTearDown(source.dispose);
    var pan = Offset.zero;
    const scale = 40.0;
    const origin = Offset(30, 350);
    Offset toScreen(Offset p) => origin + pan + Offset(p.dx, -p.dy) * scale;
    await tester.pumpWidget(
      qa.host(
        StatefulBuilder(
          builder: (_, update) => ArchitectProjectionEditor(
            controller: source,
            paths: {'front0': Path()..addRect(const Rect.fromLTWH(0, 0, 8, 3))},
            origin: Offset.zero,
            right: const Offset(1, 0),
            elevation: true,
            scale: scale,
            toScreen: toScreen,
            toView: (p) {
              final local = (p - origin - pan) / scale;
              return Offset(local.dx, -local.dy);
            },
            onNavigate: (delta, _, _) => update(() => pan += delta),
          ),
        ),
        'bg',
        GlobalKey(),
      ),
    );
    final editor = find.byType(ArchitectProjectionEditor);
    final body = tester.getTopLeft(editor) + toScreen(const Offset(2, 1.5));
    await tester.tapAt(body);
    await tester.pumpAndSettle();
    await tester.dragFrom(body, const Offset(24, 0));
    await tester.pumpAndSettle();
    expect(pan.dx, greaterThan(0));
    expect(source.canUndo, isFalse);

    await tester.tap(find.byKey(const ValueKey('projection-move')));
    await tester.pumpAndSettle();
    final grip = find.byKey(const ValueKey('projection-move-grip'));
    await tester.dragFrom(tester.getCenter(grip), const Offset(28, -20));
    await tester.pumpAndSettle();
    final afterGrip = pan;
    final shiftedBody =
        tester.getTopLeft(editor) + toScreen(const Offset(2, 1.5));
    await tester.dragFrom(shiftedBody, const Offset(-24, 0));
    await tester.pumpAndSettle();
    expect(pan.dx, lessThan(afterGrip.dx));
    expect(source.canUndo, isFalse);

    await tester.tap(find.byKey(const ValueKey('projection-move-apply')));
    await tester.pumpAndSettle();
    expect(source.undoCount, 1);
    final wall = source.project.activeStorey.walls.first;
    expect(wall.startPoint.dx, closeTo(.7, 1e-6));
    expect(wall.baseOffset, closeTo(.5, 1e-6));
  });

  testWidgets('section edits pad Z through either datum and a vertical drag', (
    tester,
  ) async {
    const pad = ArchitectTerrainBoundary(
      id: 'pad',
      polygon: [Offset(5, 1), Offset(13, 1), Offset(13, 7), Offset(5, 7)],
      elevation: 1.2,
      isFlatPad: true,
    );
    final source = ArchitectCommandController(
      ArchitectProject.starterWithCatalog(
        name: 'Pad in section',
        storeyCount: 1,
      ).copyWith(
        existingTerrain: const ArchitectTerrainSurface(
          datumElevation: 512,
          boundaries: [
            ArchitectTerrainBoundary(
              id: 'grade',
              polygon: [
                Offset.zero,
                Offset(20, 0),
                Offset(20, 8),
                Offset(0, 8),
              ],
            ),
          ],
        ),
        proposedTerrain: const ArchitectTerrainSurface(
          state: ArchitectTerrainState.proposed,
          boundaries: [pad],
        ),
        sections: const [
          ArchitectSection(id: 'cut', start: Offset(0, 3), end: Offset(20, 3)),
        ],
      ),
    );
    addTearDown(source.dispose);
    await workspace.open(tester, source);
    await views.select(tester, 'section', 'cut');
    await projection.settleProjection(tester);
    final projectionFinder = find.byType(ArchitectProjectionEditor);
    Offset screen(Offset point) =>
        tester.getTopLeft(projectionFinder) +
        tester
            .widget<ArchitectProjectionEditor>(projectionFinder)
            .toScreen(point);
    double elevation() =>
        source.project.proposedTerrain.boundaries.single.elevation;
    await tester.tapAt(screen(const Offset(11, 1.2)));
    await projection.settleProjection(tester);
    await tester.tap(find.byKey(const ValueKey('projection-properties')));
    await projection.settleProjection(tester);
    final absolute = find.byKey(
      const ValueKey('architect-terrain-prop-pad-absolute-elevation'),
    );
    final relative = find.byKey(
      const ValueKey('architect-terrain-prop-pad-elevation'),
    );
    expect(
      find.descendant(of: absolute, matching: find.text('513.2 m')),
      findsOneWidget,
    );
    await tester.tap(absolute);
    await projection.settleProjection(tester);
    for (final digit in '514.5'.split('')) {
      await tester.tap(find.byKey(ValueKey('bim-number-key-$digit')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
    await projection.settleProjection(tester);
    expect(
      find.descendant(of: relative, matching: find.text('2.5 m')),
      findsOneWidget,
    );
    final properties = find.byKey(
      const ValueKey('architect-terrain-properties'),
    );
    await tester.tap(
      find.descendant(of: properties, matching: find.byType(FilledButton)),
    );
    await projection.settleProjection(tester);
    expect(elevation(), 2.5);

    // The section worker publishes a new path after the model is committed.
    for (var i = 0; i < 100; i++) {
      final path = tester
          .widget<ArchitectProjectionEditor>(projectionFinder)
          .paths['pad'];
      if (path != null && (path.getBounds().bottom - 2.62).abs() < 1e-4) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 1));
    }
    final start = screen(const Offset(11, 2.5));
    final end = screen(const Offset(11, 3));
    final editor = tester.widget<ArchitectProjectionEditor>(projectionFinder);
    expect(editor.paths['pad']?.getBounds().bottom, closeTo(2.62, 1e-4));
    expect(tester.getRect(projectionFinder).contains(start), isTrue);
    expect(find.byKey(const ValueKey('projection-move-z')), findsOneWidget);
    final drag = await tester.startGesture(start);
    await drag.moveTo(Offset.lerp(start, end, .5)!);
    await tester.pump();
    await drag.moveTo(end);
    await tester.pump();
    expect(elevation(), 2.5);
    await drag.up();
    await projection.settleProjection(tester);
    expect(
      elevation(),
      closeTo(3, 1e-4),
      reason: 'Pointer moved ${(end - start).distance} pixels',
    );
    expect(
      source.project.proposedTerrain.boundaries.single.polygon,
      pad.polygon,
    );
    source.undo();
    await projection.settleProjection(tester);
    expect(elevation(), 2.5);
    source.undo();
    await projection.settleProjection(tester);
    expect(elevation(), 1.2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'workspace roof pans from its body and snaps from its move grip',
    (tester) async {
      final source = ArchitectCommandController(
        roof_fixture.roofSnapProject().copyWith(
          sections: const [roof_fixture.roofSnapCut],
        ),
      );
      addTearDown(source.dispose);
      await workspace.open(tester, source);
      await views.select(tester, 'section', 'cut');
      final roof = source.project.activeStorey.roofs.last;
      final z = roof.undersideElevationAt(const Offset(6, 2)) + .1;
      // Section views reflect legacy station coordinates: 10 - 7 = 3.
      await workspace.wallTap(tester, Offset(3, -z));
      await projection.settleProjection(tester);
      expect(
        find.byKey(const ValueKey('projection-roof-snap')),
        findsOneWidget,
      );
      final body = workspace.screen(tester, Offset(3, -z));
      await tester.dragFrom(body, const Offset(20, 32));
      await projection.settleProjection(tester);
      expect(workspace.screen(tester, Offset(3, -z)), isNot(body));
      expect(source.canUndo, isFalse);
      expect(source.project.activeStorey.roofs.last.baseElevationOffset, 3.25);
      await tester.tap(find.byKey(const ValueKey('projection-move')));
      await tester.pump();
      final grip = find.byKey(const ValueKey('projection-move-grip'));
      final start = tester.getCenter(grip);
      final scale = workspace.camera(tester).scale;
      final gesture = await tester.startGesture(start);
      await gesture.moveTo(start + Offset(0, .1 * scale));
      await tester.pump();
      await gesture.moveTo(start + Offset(0, .22 * scale));
      await tester.pump();
      expect(source.canUndo, isFalse);
      await gesture.up();
      await projection.settleProjection(tester);
      expect(source.canUndo, isFalse);
      await tester.tap(find.byKey(const ValueKey('projection-move-apply')));
      await projection.settleProjection(tester);
      expect(source.undoCount, 1);
      expect(
        source.project.activeStorey.roofs.last.baseElevationOffset,
        closeTo(3, 1e-5),
      );
      source.undo();
      await projection.settleProjection(tester);
      expect(source.project.activeStorey.roofs.last.baseElevationOffset, 3.25);
      // The toggle is local UI state and never creates model history.
      await tester.tap(find.byKey(const ValueKey('projection-roof-snap')));
      await projection.settleProjection(tester);
      expect(source.canUndo, isFalse);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('projection-roof-snap')),
            )
            .isSelected,
        isFalse,
      );
      await tester.tap(find.byKey(const ValueKey('projection-move')));
      await tester.pump();
      final gripStart = tester.getCenter(grip);
      final canceled = await tester.startGesture(gripStart);
      await canceled.moveTo(gripStart - Offset(0, .3 * scale));
      await tester.pump();
      await canceled.cancel();
      await tester.pump();
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('projection-move-apply')),
            )
            .onPressed,
        isNull,
      );
      await tester.dragFrom(tester.getCenter(grip), Offset(0, -.3 * scale));
      await tester.pump();
      expect(
        tester.widget<IconButton>(
          find.byKey(const ValueKey('projection-move-apply')),
        ).onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const ValueKey('projection-move-cancel')));
      await projection.settleProjection(tester);
      expect(source.canUndo, isFalse);
      expect(source.project.activeStorey.roofs.last.baseElevationOffset, 3.25);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'phone roof accepts a two millimetre move and retains it after reopening',
    (tester) async {
      await qa.phone(tester);
      final source = ArchitectCommandController(
        roof_fixture.roofSnapProject().copyWith(
          units: ArchitectUnit.centimeters,
          sections: const [roof_fixture.roofSnapCut],
        ),
      );
      addTearDown(source.dispose);
      await workspace.open(tester, source);
      await views.select(tester, 'section', 'cut');
      final roof = source.project.activeStorey.roofs.last;
      final z = roof.undersideElevationAt(const Offset(6, 2)) + .1;
      await workspace.wallTap(tester, Offset(3, -z));
      await projection.settleProjection(tester);
      await tester.tap(find.byKey(const ValueKey('projection-move')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('projection-move-z')));
      await enterNumber(tester, '0.2'); // Project units are centimetres.
      expect(source.canUndo, isFalse);
      await tester.tap(find.byKey(const ValueKey('projection-move-apply')));
      await projection.settleProjection(tester);
      expect(source.undoCount, 1);
      expect(
        source.project.activeStorey.roofs.last.baseElevationOffset,
        closeTo(roof.baseElevationOffset + .002, 1e-8),
      );
      final reopened = ArchitectCommandController(
        ArchitectProject.fromJson(source.project.toJson()),
      );
      addTearDown(reopened.dispose);
      expect(
        reopened.project.activeStorey.roofs.last.baseElevationOffset,
        closeTo(roof.baseElevationOffset + .002, 1e-8),
      );
      expect(reopened.project.activeStorey.roofs.last.attachToWalls, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'main facade edits actual opening and rejects a move through its neighbour',
    (tester) async {
      final source = ArchitectCommandController(fixture.elevationProject());
      addTearDown(source.dispose);
      await workspace.open(tester, source);
      await views.select(tester, 'elevation', fixture.facade.id);
      await workspace.wallTap(tester, const Offset(-2.4, -1.6));
      await projection.settleProjection(tester);
      final actionBar = find.byKey(const ValueKey('architect-selection-bar'));
      expect(actionBar, findsOneWidget);
      for (final field in ['width', 'height', 'sill']) {
        final chip = find.byKey(ValueKey('window-$field-input'));
        expect(chip, findsOneWidget);
        expect(
          tester.getRect(chip).top,
          greaterThan(tester.getRect(actionBar).bottom),
        );
      }
      expect(
        find.byKey(const ValueKey('projection-properties')),
        findsOneWidget,
      );
      final l = tester.element(find.byType(ArchitectProjectionEditor)).l10n;
      for (final key in ['left', 'right', 'sill', 'head']) {
        expect(find.byKey(ValueKey('projection-distance-$key')), findsNothing);
      }
      final head = projection.projectionMeasureBadge(
        tester,
        l.architectProjectionHead,
      );
      await tester.tapAt(head.center);
      await tester.pump(kDoubleTapTimeout);
      await enterNumber(tester, '0.25');
      expect(
        source.project.storeys.first.walls.first.windows.first.sillHeight,
        closeTo(1.15, 1e-6),
      );
      expect(source.undoCount, 1);
      await tester.tap(find.byKey(const ValueKey('projection-move-x')));
      await enterNumber(tester, '2');
      expect(source.undoCount, 1);
      expect(
        source.project.storeys.first.walls.first.windows.first.offsetRatio,
        .2,
      );
      await tester.tap(find.byKey(const ValueKey('projection-properties')));
      await projection.settleProjection(tester);
      expect(find.byType(ArchitectElementPropertiesDialog), findsOneWidget);
      expect(
        find.byKey(const ValueKey('architect-property-width')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
      await projection.settleProjection(tester);
      source.undo();
      await projection.settleProjection(tester);
      expect(
        source.project.storeys.first.walls.first.windows.first.sillHeight,
        .9,
      );
      expect(source.project.elevations.single.drawing.cadPrimitives, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'main section moves opening vertically and records one drag transaction',
    (tester) async {
      final source = ArchitectCommandController(
        fixture.elevationProject().copyWith(
          sections: const [
            ArchitectSection(
              id: 'cut',
              start: Offset(-1, 0),
              end: Offset(9, 0),
            ),
          ],
        ),
      );
      addTearDown(source.dispose);
      await workspace.open(tester, source);
      await views.select(tester, 'section', 'cut');
      await workspace.wallTap(tester, const Offset(7.4, -1.6));
      await projection.settleProjection(tester);
      expect(
        find.byKey(const ValueKey('projection-properties')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('projection-move-x')), findsNothing);
      final start = workspace.screen(tester, const Offset(7.4, -1.6));
      final scale = workspace.camera(tester).scale;
      final gesture = await tester.startGesture(start);
      await gesture.moveTo(start + Offset(0, -.15 * scale));
      await tester.pump();
      expect(source.canUndo, isFalse);
      await gesture.moveTo(start + Offset(0, -.25 * scale));
      await tester.pump();
      await gesture.up();
      await projection.settleProjection(tester);
      expect(source.undoCount, 1);
      expect(
        source.project.storeys.first.walls.first.windows.first.sillHeight,
        greaterThan(.9),
      );
      expect(
        source.project.storeys.first.walls.first.windows.first.offsetRatio,
        .2,
      );
      expect(tester.takeException(), isNull);
    },
  );
  for (final locale in ['bg', 'en']) {
    testWidgets(
      'phone section snaps roof edges and allows free movement ($locale)',
      (tester) async {
        await qa.phone(tester);
        final source = ArchitectCommandController(
          roof_fixture.roofSnapProject().copyWith(
            sections: const [roof_fixture.roofSnapCut],
          ),
        );
        addTearDown(source.dispose);
        final capture = GlobalKey();
        await tester.pumpWidget(
          qa.host(
            ArchitectBuildingSectionsScreen(controller: source),
            locale,
            capture,
          ),
        );
        await projection.settleProjection(tester);
        var editor = tester.widget<ArchitectProjectionEditor>(
          find.byType(ArchitectProjectionEditor),
        );
        final roof = source.project.activeStorey.roofs.last;
        final point = Offset(
          3,
          roof.undersideElevationAt(const Offset(6, 2)) + .1,
        );
        final viewer = tester.widget<InteractiveViewer>(
          find.ancestor(
            of: find.byKey(const ValueKey('building-section-view')),
            matching: find.byType(InteractiveViewer),
          ),
        );
        navigateArchitectProjection(
          viewer.transformationController!,
          Offset.zero,
          3,
          editor.toScreen(point),
        );
        await projection.settleProjection(tester);
        editor = tester.widget<ArchitectProjectionEditor>(
          find.byType(ArchitectProjectionEditor),
        );
        final origin = tester.getTopLeft(
          find.byType(ArchitectProjectionEditor),
        );
        await tester.tapAt(origin + editor.toScreen(point));
        await projection.settleProjection(tester);
        final snapButton = find.byKey(const ValueKey('projection-roof-snap'));
        expect(tester.widget<IconButton>(snapButton).isSelected, isTrue);
        expect(
          tester.widget<IconButton>(snapButton).tooltip,
          locale == 'bg' ? 'Прилепване (Snap): Включено' : 'Snap: Enabled',
        );
        for (final snapEnabled in [true, false]) {
          if (!snapEnabled) {
            await tester.tap(snapButton);
            await projection.settleProjection(tester);
          }
          await tester.tap(find.byKey(const ValueKey('projection-move')));
          await tester.pump();
          editor = tester.widget<ArchitectProjectionEditor>(
            find.byType(ArchitectProjectionEditor),
          );
          final start = tester.getCenter(
            find.byKey(const ValueKey('projection-move-grip')),
          );
          final direction = snapEnabled ? 1 : -1;
          final gesture = await tester.startGesture(start);
          await gesture.moveTo(
            start + Offset(0, direction * .1 * editor.scale),
          );
          await tester.pump();
          await gesture.moveTo(
            start + Offset(20, direction * .22 * editor.scale),
          );
          await tester.pump();
          expect(source.canUndo, isFalse);
          if (snapEnabled) {
            await qa.capturePhone(tester, capture, 'roof-edge-snap-$locale');
          }
          await gesture.up();
          await projection.settleProjection(tester);
          expect(source.canUndo, isFalse);
          await tester.tap(find.byKey(const ValueKey('projection-move-apply')));
          await projection.settleProjection(tester);
          expect(source.undoCount, 1);
          expect(
            source.project.activeStorey.roofs.last.baseElevationOffset,
            closeTo(snapEnabled ? 3 : 3.47, 1e-5),
          );
          expect(source.project.activeStorey.roofs.last.points, roof.points);
          source.undo();
          await projection.settleProjection(tester);
        }
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'phone standalone facade exposes editable clearances ($locale)',
      (tester) async {
        await qa.phone(tester);
        final p = fixture.elevationProject();
        final source = ArchitectCommandController(
          p.copyWith(
            storeys: [
              p.storeys.first,
              p.storeys.last.copyWith(
                roofs: [
                  ArchitectRoofPlane(
                    id: 'left-roof',
                    storeyId: 's1',
                    eavesEdgeIndex: 3,
                    points: [
                      const Offset(-.5, -.5),
                      const Offset(4, -.5),
                      const Offset(4, 5.5),
                      const Offset(-.5, 5.5),
                    ],
                    slopeDegrees: 30,
                    eavesOverhang: .5,
                  ),
                  ArchitectRoofPlane(
                    id: 'right-roof',
                    storeyId: 's1',
                    eavesEdgeIndex: 1,
                    points: [
                      const Offset(4, -.5),
                      const Offset(8.5, -.5),
                      const Offset(8.5, 5.5),
                      const Offset(4, 5.5),
                    ],
                    slopeDegrees: 30,
                    eavesOverhang: .5,
                  ),
                ],
              ),
            ],
          ),
        );
        addTearDown(source.dispose);
        final capture = GlobalKey();
        await tester.pumpWidget(
          qa.host(
            ArchitectElevationsScreen(controller: source),
            locale,
            capture,
          ),
        );
        await projection.settleProjection(tester);
        await tester.tap(
          find.byKey(const ValueKey('architect-facade-plan-toggle')),
        );
        await projection.settleProjection(tester);
        await qa.capturePhone(
          tester,
          capture,
          'facade-operation-slopes-$locale',
        );
        final editor = tester.widget<ArchitectProjectionEditor>(
          find.byType(ArchitectProjectionEditor),
        );
        final rect = tester.getRect(find.byType(ArchitectProjectionEditor));
        await tester.tapAt(
          rect.topLeft + editor.toScreen(const Offset(-2.4, 1.6)),
        );
        await projection.settleProjection(tester);
        final l = tester.element(find.byType(ArchitectProjectionEditor)).l10n;
        final sill = projection.projectionMeasureBadge(
          tester,
          l.architectPropertySill,
        );
        expect(
          find.byKey(const ValueKey('projection-distance-sill')),
          findsNothing,
        );
        await qa.capturePhone(tester, capture, 'editable-facade-$locale');
        await tester.tapAt(sill.center);
        await tester.pump(kDoubleTapTimeout);
        await enterNumber(tester, '1.0');
        expect(
          source.project.storeys.first.walls.first.windows.first.sillHeight,
          closeTo(1, 1e-6),
        );
        final width = find.byKey(const ValueKey('window-width-input'));
        final height = find.byKey(const ValueKey('window-height-input'));
        final sillInput = find.byKey(const ValueKey('window-sill-input'));
        expect(tester.getTopLeft(width).dy, tester.getTopLeft(height).dy);
        expect(tester.getTopLeft(width).dy, tester.getTopLeft(sillInput).dy);
        expect(find.descendant(
          of: width,
          matching: find.textContaining(l.architectOpeningWidthShort),
        ), findsOneWidget);
        await tester.tap(width);
        await tester.pumpAndSettle();
        for (final digit in ['1', '1', '0']) {
          await tester.tap(find.byKey(ValueKey('bim-number-key-$digit')));
          await tester.pump();
        }
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await projection.settleProjection(tester);
        expect(
          source.project.storeys.first.walls.first.windows.first.width,
          1.1,
        );
        expect(source.undoCount, 2);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'phone standalone section exposes native opening properties ($locale)',
      (tester) async {
        await qa.phone(tester);
        tester.view.physicalSize = const Size(320, 844);
        final source = ArchitectCommandController(
          fixture.elevationProject().copyWith(
            sections: const [
              ArchitectSection(
                id: 'cut',
                start: Offset(-1, 0),
                end: Offset(9, 0),
              ),
            ],
          ),
        );
        addTearDown(source.dispose);
        final capture = GlobalKey();
        await tester.pumpWidget(
          qa.host(
            ArchitectBuildingSectionsScreen(controller: source),
            locale,
            capture,
          ),
        );
        await projection.settleProjection(tester);
        final editor = tester.widget<ArchitectProjectionEditor>(
          find.byType(ArchitectProjectionEditor),
        );
        final rect = tester.getRect(find.byType(ArchitectProjectionEditor));
        await tester.tapAt(
          rect.topLeft + editor.toScreen(const Offset(7.4, 1.6)),
        );
        await projection.settleProjection(tester);
        final candidate = find.byKey(
          const ValueKey('architect-candidate-list'),
        );
        expect(candidate, findsOneWidget);
        expect(
          find.byKey(const ValueKey('architect-selection-bar')),
          findsNothing,
        );
        await tester.tap(candidate);
        await projection.settleProjection(tester);
        expect(
          find.byKey(const ValueKey('projection-properties')),
          findsOneWidget,
        );
        final openingRows = [
          for (final name in ['width', 'height', 'sill'])
            tester.getTopLeft(find.byKey(ValueKey('window-$name-input'))).dy,
        ];
        expect(openingRows.toSet(), hasLength(1));
        await tester.tap(find.byKey(const ValueKey('projection-move-z')));
        await enterNumber(tester, '0.1');
        expect(
          source.project.storeys.first.walls.first.windows.first.sillHeight,
          closeTo(1, 1e-6),
        );
        await qa.capturePhone(tester, capture, 'editable-section-$locale');
        await tester.tap(find.byKey(const ValueKey('projection-properties')));
        await projection.settleProjection(tester);
        final casingSwitch = find.byKey(
          const ValueKey('architect-property-hasCasing'),
        );
        await tester.ensureVisible(casingSwitch);
        await tester.tap(casingSwitch);
        await tester.pumpAndSettle();
        final casingDialog = find.byKey(
          const ValueKey('architect-opening-casing-dialog'),
        );
        expect(casingDialog, findsOneWidget);
        final l = tester.element(casingDialog).l10n;
        final left = find.widgetWithText(FilterChip, l.architectOpeningCasingLeft);
        await tester.ensureVisible(left);
        await tester.tap(left);
        await tester.pumpAndSettle();
        expect(tester.widget<FilterChip>(left).selected, isFalse);
        await tester.tap(find.byKey(const ValueKey('architect-opening-casing-apply')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
        await projection.settleProjection(tester);
        final window = source.project.storeys.first.walls.first.windows.first;
        expect(window.effectiveHasCasing, isTrue);
        expect(window.resolvedStyle?.includeLeftCasing, isFalse);
        source.undo();
        await projection.settleProjection(tester);
        expect(
          source.project.storeys.first.walls.first.windows.first.effectiveHasCasing,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
