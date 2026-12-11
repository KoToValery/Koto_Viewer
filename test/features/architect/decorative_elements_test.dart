import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elevation.dart';
import 'package:kotoview/src/features/architect/models/architect_door.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/models/architect_window.dart';
import 'package:kotoview/src/features/architect/rendering/architect_offset_grip.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/screens/decorative_editor_screen.dart';
import 'package:kotoview/src/features/architect/services/architect_building_elevation.dart';
import 'package:kotoview/src/features/architect/services/architect_building_section.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_decorative_geometry.dart';
import 'package:kotoview/src/features/architect/services/architect_decorative_library_service.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_polygon_geometry.dart';
import 'package:kotoview/src/features/architect/services/architect_profile_reference.dart';
import 'package:kotoview/src/features/architect/services/architect_profile_snap.dart';
import 'package:kotoview/src/features/architect/services/architect_projection_editing.dart';
import 'package:kotoview/src/features/architect/services/architect_projection_snap.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/widgets/architect_decorative_drafting_overlay.dart';
import 'package:kotoview/src/features/architect/widgets/architect_numeric_keypad.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_editor.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'package:kotoview/src/features/bim_editing/interaction/bim_pointer_interaction.dart';
import 'architect_projection_test_helper.dart' as projection;
import 'architect_tool_test_helper.dart' as tools;
import 'architect_workspace_interaction_test.dart' as workspace;
import 'architect_workspace_views_test.dart' as views;

const sampleProfile = ArchitectDecorativeElement(
  id: 'example',
  spanLength: 2,
  depth: .18,
  frontPolygon: [Offset.zero, Offset(2, 0), Offset(2, .22), Offset(0, .22)],
  sidePolygon: [
    Offset.zero,
    Offset(.05, 0),
    Offset(.18, .16),
    Offset(.18, .22),
    Offset(0, .22),
  ],
);

void main() {
  test('Profile snaps find sloped edges and both drafting guides', () {
    final outline = Path()
      ..addPolygon(const [Offset.zero, Offset(4, 0), Offset(2, 2)], true);
    final edge = ArchitectProfileSnap.resolve(
      raw: const Offset(3.05, 1.02),
      scale: 100,
      paths: [outline],
    );
    expect(edge.isSnapped, isTrue);
    expect(edge.point.dx + edge.point.dy, closeTo(4, 1e-5));
    final emptyCorner = ArchitectProfileSnap.resolve(
      raw: const Offset(4, 2),
      scale: 100,
      paths: [outline],
    );
    expect(emptyCorner.isSnapped, isFalse);
    final aligned = ArchitectProfileSnap.resolve(
      raw: const Offset(.03, 1.52),
      scale: 100,
      anchors: const [Offset(2, 1.5), Offset.zero],
    );
    expect(aligned.magneticGuides, hasLength(2));
    expect(aligned.point.dx, closeTo(0, 1e-9));
    expect(aligned.point.dy, closeTo(1.5, 1e-9));
  });

  test(
    'Profile edits keep the stationary vertex and prune affected collinearity',
    () {
      const ring = [Offset.zero, Offset(2, 0), Offset(2, 2), Offset(0, 2)];
      expect(
        BimPolygonGeometry.moveVertex(
          ring,
          1,
          ring.last,
          mergeNonAdjacent: true,
        ),
        [ring[0], ring[2], ring[3]],
      );
      expect(BimPolygonGeometry.moveVertex(ring, 0, ring.last), ring.skip(1));
      final withMidpoint = BimPolygonGeometry.insertMidpoint(ring, 3)!;
      final displaced = BimPolygonGeometry.offsetEdge(
        withMidpoint,
        1,
        1,
        pruneCollinear: true,
      )!;
      expect(displaced, hasLength(5));
      expect(displaced, contains(const Offset(0, 1)));
      expect(displaced, isNot(contains(ring[1])));
      expect(displaced, isNot(contains(ring[2])));
      final shortened = BimPolygonGeometry.offsetEdge(
        displaced,
        displaced.indexOf(const Offset(3, 0)),
        -1.5,
        pruneCollinear: true,
      )!;
      expect(shortened, hasLength(5));
      expect(shortened, contains(const Offset(1.5, 0)));
      expect(shortened, isNot(contains(const Offset(3, 0))));
    },
  );

  test('Library overwrite and save as new persist distinct profiles', () async {
    SharedPreferences.setMockInitialValues({});
    final library = ArchitectDecorativeLibraryService.forTesting();
    addTearDown(library.dispose);
    final source = sampleProfile;
    final profile = await library.saveTemplate(source.copyWith(name: 'One'));
    final copy = await library.saveTemplate(
      profile.copyWith(name: 'Two'),
      asNew: true,
    );
    final overwritten = await library.saveTemplate(
      profile.copyWith(name: 'Edited'),
    );
    expect(copy.id, isNot(profile.id));
    expect(overwritten.id, profile.id);
    final reopened = ArchitectDecorativeLibraryService.forTesting();
    addTearDown(reopened.dispose);
    await reopened.init();
    expect(
      {for (final item in reopened.customTemplates) item.id: item.name},
      {profile.id: 'Edited', copy.id: 'Two'},
    );
  });

  test('Section transforms use its right axis and keep the solid pivot', () {
    final element = sampleProfile.copyWith(
      tangent: const Offset(1, 0),
      normal: const Offset(0, 1),
    );
    final source = ArchitectDecorativeGeometry.buildLocalMesh(element);
    final all = source.expand((t) => [t.v0, t.v1, t.v2]).toList();
    final ys = all.map((v) => v.y);
    final zs = all.map((v) => v.z);
    final cy = (ys.reduce(math.min) + ys.reduce(math.max)) / 2;
    final cz = (zs.reduce(math.min) + zs.reduce(math.max)) / 2;
    const right = Offset(0, 1);
    final rotated = element.transformedInView(right, radians: math.pi / 2);
    final restored = ArchitectDecorativeElement.fromJson(rotated.toJson());
    final rotatedMesh = ArchitectDecorativeGeometry.buildLocalMesh(restored);
    final mirrored = element.transformedInView(right, verticalMirror: true);
    final mirrorMesh = ArchitectDecorativeGeometry.buildLocalMesh(mirrored);
    for (var i = 0; i < source.length; i++) {
      final p = source[i].v0, r = rotatedMesh[i].v0, m = mirrorMesh[i].v0;
      expect(r.x, closeTo(p.x, 1e-8));
      expect(r.y, closeTo(cy - (p.z - cz), 1e-8));
      expect(r.z, closeTo(cz + (p.y - cy), 1e-8));
      expect(m.x, closeTo(p.x, 1e-8));
      expect(m.y, closeTo(2 * cy - p.y, 1e-8));
      expect(m.z, closeTo(p.z, 1e-8));
    }
  });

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
    test('Studio projects nearby wall edges into the placed profile', () async {
      final project = sampleProject();
      final profile = sampleProfile.copyWith(
        origin: const Offset(1, -.15),
        normal: const Offset(0, -1),
        baseOffset: .8,
      );
      final reference = await ArchitectProfileReference.build(
        project: project,
        storey: project.activeStorey,
        element: profile,
        front: true,
      );
      final snap = ArchitectProfileSnap.resolve(
        raw: const Offset(-.965, .6),
        scale: 100,
        paths: reference!.localPaths(profile, front: true),
      );
      expect(snap.isSnapped, isTrue);
      expect(snap.point.dx, closeTo(-1, 1e-5));
      expect(snap.point.dy, closeTo(.6, 1e-5));
    });

    testWidgets('section moves the profile grip to an insulation edge', (
      tester,
    ) async {
      final project = sampleProject();
      const profile = ArchitectDecorativeElement(
        id: 'profile',
        frontPolygon: [],
        sidePolygon: [],
      );
      final controller = ArchitectCommandController(
        project.updateActiveStorey(
          project.activeStorey.copyWith(decorativeElements: [profile]),
        ),
      );
      addTearDown(controller.dispose);
      const bounds = Rect.fromLTRB(1, 1, 1.5, 1.5);
      Offset toScreen(Offset p) => Offset(100 + p.dx * 100, 480 - p.dy * 100);
      final moveGrip = toScreen(bounds.bottomCenter) - const Offset(0, 50);
      var navigationUpdates = 0;
      var overlayPicks = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArchitectProjectionEditor(
              controller: controller,
              initialSelection: profile.id,
              paths: {
                profile.id: Path()..addRect(bounds),
                'wall_1': Path()..addRect(const Rect.fromLTRB(1.8, 0, 3, 3)),
              },
              wallLayers: [
                ('wall_1', Path()..addRect(const Rect.fromLTRB(1.8, 0, 2, 3))),
              ],
              origin: Offset.zero,
              right: const Offset(1, 0),
              elevation: false,
              toView: (p) => Offset((p.dx - 100) / 100, (480 - p.dy) / 100),
              toScreen: toScreen,
              scale: 100,
              onNavigate: (_, _, _) => navigationUpdates++,
              hitDrawingOverlay: (p) =>
                  (p - moveGrip).distance < 30 ? 'underlay' : null,
              onPickDrawingOverlay: (_, _, {required contextMenu}) =>
                  overlayPicks++,
            ),
          ),
        ),
      );
      final oldStretchGrip =
          toScreen(Offset(bounds.right, bounds.center.dy)) +
          ArchitectOffsetGrip.diagonal(50);
      await tester.dragFrom(oldStretchGrip, const Offset(60, 0));
      expect(navigationUpdates, greaterThan(0));
      expect(controller.undoCount, 0);

      navigationUpdates = 0;
      await tester.tapAt(moveGrip);
      await tester.pump(kDoubleTapTimeout);
      await tester.dragFrom(moveGrip, const Offset(47, -28));
      await tester.pump(kDoubleTapTimeout);
      expect(navigationUpdates, 0);
      expect(overlayPicks, 0);
      expect(controller.undoCount, 1);
      final moved = controller.project.activeStorey.decorativeElements.single;
      expect(moved.origin.dx, closeTo(.5, 1e-8));
      expect(moved.baseOffset, closeTo(.28, 1e-8));
      expect(moved.spanLength, profile.spanLength);
      controller.undo();
      expect(
        controller.project.activeStorey.decorativeElements.single.origin,
        profile.origin,
      );
      controller.redo();
      expect(
        controller.project.activeStorey.decorativeElements.single.origin,
        moved.origin,
      );
    });

    test('profile movement snaps to door and window edges', () {
      final project = sampleProject();
      final storey = project.activeStorey;
      final wall = storey.walls.single.copyWith(
        doors: const [
          ArchitectDoor(
            id: 'door',
            wallId: 'wall_1',
            offsetRatio: .25,
            uuid: 'd',
          ),
        ],
        windows: const [
          ArchitectWindow(
            id: 'window',
            wallId: 'wall_1',
            offsetRatio: .75,
            uuid: 'w',
          ),
        ],
      );
      final snap = ArchitectProjectionSnap.decorative(
        project.updateActiveStorey(storey.copyWith(walls: [wall])),
        {
          'profile': Path()..addRect(const Rect.fromLTRB(0, 0, .5, .5)),
          'door': Path()..addRect(const Rect.fromLTRB(2, 0, 3, 2)),
          'window': Path()..addRect(const Rect.fromLTRB(4, 1, 5, 2)),
        },
        'profile',
      );
      final door = snap.resolve(const Offset(1.46, 1), .1, horizontal: true);
      expect(door.delta.dx, closeTo(1.5, 1e-8));
      final window = snap.resolve(
        const Offset(4.2, 2.03),
        .1,
        horizontal: true,
      );
      expect(window.delta.dy, closeTo(2, 1e-8));
    });

    testWidgets(
      'facade profiles use guides, exact dimensions and closed strip contours',
      (tester) async {
        final model = ArchitectCommandController(
          sampleProject().copyWith(units: ArchitectUnit.meters),
        );
        final elementTool = ArchitectElementTool();
        addTearDown(model.dispose);
        addTearDown(elementTool.dispose);
        Widget app(ArchitectTool tool) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArchitectDecorativeDraftingOverlay(
              key: ValueKey(tool),
              controller: model,
              elementTool: elementTool,
              activeTool: tool,
              paths: const {},
              origin: Offset.zero,
              right: const Offset(1, 0),
              inward: const Offset(0, 1),
              elevation: true,
              toView: (point) => point / 100,
              toScreen: (point) => point * 100,
              scale: 100,
              onFinish: (_) {},
            ),
          ),
        );
        await tester.pumpWidget(app(ArchitectTool.decorativeProfile));
        for (final point in const [
          Offset(160, 140),
          Offset(280, 264),
          Offset(163, 300),
        ]) {
          await tester.tapAt(point, kind: PointerDeviceKind.mouse);
          await tester.pump();
        }
        await tester.tap(find.byKey(const ValueKey('decorative-draft-finish')));
        await tester.pumpAndSettle();
        final contour =
            model.project.activeStorey.decorativeElements.single.frontPolygon;
        final diagonal = contour[1] - contour[0];
        expect(diagonal.dx, closeTo(diagonal.dy, 1e-8));
        expect(contour[2].dx, closeTo(contour[0].dx, 1e-8));

        Future<void> enterNumber(String number) async {
          for (final key in number.split('')) {
            await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
            await tester.pump();
          }
          await tester.tap(
            find.byKey(const ValueKey('bim-numeric-dialog-apply')),
          );
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(app(ArchitectTool.decorativeFrame));
        await tester.tapAt(
          const Offset(160, 140),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('decorative-draft-exact')));
        await tester.pumpAndSettle();
        final fields = find.byType(ArchitectNumericFormField);
        expect(fields, findsNWidgets(2));
        for (final (index, digit) in [(0, 2), (1, 1)]) {
          await tester.tap(fields.at(index));
          await tester.pumpAndSettle();
          await enterNumber('$digit');
        }
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        final frame = model.project.activeStorey.decorativeElements.last;
        expect(frame.spanLength, closeTo(2, 1e-8));
        expect(frame.height, closeTo(1, 1e-8));

        await tester.pumpWidget(app(ArchitectTool.decorativeProfile));
        Future<void> mode(String label) async {
          await tester.tap(
            find.byKey(const ValueKey('decorative-profile-shape')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }

        Future<void> pick(Offset location) async {
          await tester.tapAt(location);
          await tester.pump();
        }

        await mode('Rectangle');
        await pick(const Offset(160, 140));
        await pick(const Offset(300, 240));
        final rectangle = model.project.activeStorey.decorativeElements.last;
        expect(rectangle.frontPolygon, hasLength(4));
        expect(rectangle.frontHoles, isEmpty);
        expect(rectangle.height, closeTo(1, 1e-8));

        await mode('Circle');
        await pick(const Offset(250, 240));
        await tester.tap(find.byKey(const ValueKey('decorative-draft-exact')));
        await tester.pumpAndSettle();
        await enterNumber('0.5');
        final circle = model.project.activeStorey.decorativeElements.last;
        expect(circle.spanLength, closeTo(1, 1e-8));
        expect(circle.height, closeTo(1, 1e-8));

        await mode('Flat strip');
        await tester.tap(
          find.byKey(const ValueKey('decorative-strip-dimensions')),
        );
        await tester.pumpAndSettle();
        expect(fields, findsNWidgets(2));
        for (final (index, value) in ['0.2', '0.06'].indexed) {
          await tester.tap(fields.at(index));
          await tester.pumpAndSettle();
          await enterNumber(value);
        }
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        for (final point in const [
          Offset(160, 140),
          Offset(300, 140),
          Offset(300, 240),
          Offset(160, 240),
          Offset(160, 140),
        ]) {
          await pick(point);
        }
        final strip = model.project.activeStorey.decorativeElements.last;
        expect(strip.frontHoles, hasLength(1));
        expect(strip.spanLength, closeTo(1.6, 1e-8));
        expect(
          strip.frontHoles.single.map((p) => p.dx).reduce(math.min),
          closeTo(.2, 1e-8),
        );
        expect(strip.depth, closeTo(.06, 1e-8));
        expect(ArchitectDecorativeGeometry.buildLocalMesh(strip), isNotEmpty);
        model.undo();
        expect(model.project.activeStorey.decorativeElements.last.id, circle.id);
        model.redo();
        expect(model.project.activeStorey.decorativeElements.last.id, strip.id);
      },
    );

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
        final category = find.byKey(
          const ValueKey('architect-category-rail-decorative'),
        );
        expect(tester.widget<IconButton>(category).onPressed, isNull);
        await views.select(tester, 'section', 'sec_1');
        expect(tester.widget<IconButton>(category).onPressed, isNotNull);
        await views.select(tester, 'elevation', 'elev_1');
        expect(tester.widget<IconButton>(category).onPressed, isNotNull);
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
        await tester.tapAt(draftScreen(const Offset(-1, .8)));
        await tester.pump();
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: draftScreen(const Offset(1, .83)));
        await mouse.moveTo(draftScreen(const Offset(1, .81)));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('decorative-draft-exact')));
        await tester.pumpAndSettle();
        Future<void> keypad(String digits) async {
          for (final digit in digits.split('')) {
            await tester.tap(find.byKey(ValueKey('bim-number-key-$digit')));
            await tester.pump();
          }
        }

        await mouse.removePointer();
        await keypad(model.project.units.toUnit(2).round().toString());
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await tester.pumpAndSettle();
        for (final point in const [Offset(1, 2.2), Offset(-1, 2.2)]) {
          await tester.tapAt(draftScreen(point));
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
        for (final name in ['span', 'depth', 'offset']) {
          expect(find.byKey(ValueKey('projection-decor-$name')), findsNothing);
        }
        expect(decor.spanLength, closeTo(2, .02));
        expect(
          decor.frontPolygon[1].dy,
          closeTo(decor.frontPolygon.first.dy, .001),
        );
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

        await tester.tap(find.byKey(const ValueKey('projection-decor-rotate')));
        await tester.pumpAndSettle();
        await keypad('90');
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await projection.settleProjection(tester);
        expect(
          model
              .project
              .activeStorey
              .decorativeElements
              .single
              .projectionTransform,
          hasLength(9),
        );
        await tester.tap(find.byKey(const ValueKey('projection-decor-mirror')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('decorative-mirror-vertical')),
        );
        await projection.settleProjection(tester);
        final basis = model
            .project
            .activeStorey
            .decorativeElements
            .single
            .projectionBasis;
        expect(basis[0].cross(basis[1]).dot(basis[2]), closeTo(-1, 1e-8));
        model.undo();
        model.undo();
        await projection.settleProjection(tester);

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
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        await tester.tapAt(tester.getTopLeft(editor) + updated.toScreen(body));
        await tester.pumpAndSettle();
        await tester.tap(properties);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('decorative-studio-menu')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete model'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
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

    testWidgets('section profile can be drawn with ordinary touch taps', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final model = ArchitectCommandController(sampleProject());
      addTearDown(model.dispose);
      await workspace.open(tester, model);
      await views.select(tester, 'section', 'sec_1');
      await tools.chooseCategory(tester, ArchitectToolCategory.decorative);
      await tester.tap(
        find.byKey(const ValueKey('architect-tool-decorativeProfile')),
      );
      await projection.settleProjection(tester);
      final draft = find.byType(ArchitectDecorativeDraftingOverlay);
      final overlay = tester.widget<ArchitectDecorativeDraftingOverlay>(draft);
      for (final p in const [
        Offset(1.05, 1),
        Offset(1.65, 1),
        Offset(1.65, 1.6),
        Offset(1.05, 1.6),
        Offset(1.05, 1),
      ]) {
        await tester.tapAt(tester.getTopLeft(draft) + overlay.toScreen(p));
        await tester.pump();
      }
      await projection.settleProjection(tester);
      final profile = model.project.activeStorey.decorativeElements.single;
      expect(profile.mode, ArchitectDecorativeCreationMode.section);
      expect(profile.sidePolygon, hasLength(4));
      expect(model.undoCount, 1);
      expect(find.byType(ArchitectProjectionEditor), findsOneWidget);
    });

    testWidgets('blank studio draws a profile wider than its initial view', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const DecorativeEditorScreen(),
        ),
      );
      final canvas = tester.getRect(
        find.byKey(const ValueKey('studio-contour-front')),
      );
      final save = find.byKey(const ValueKey('decorative-studio-apply'));
      expect(tester.widget<IconButton>(save).onPressed, isNull);
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('studio-draw-outline')));
      await tester.pump();
      final first = Offset(canvas.left + 38, canvas.center.dy + 60);
      final second = Offset(canvas.right - 38, first.dy);
      await tester.tapAt(first);
      await tester.pump();
      await tester.dragFrom(
        first + const Offset(0, BimPointerInteraction.touchClearancePx),
        second - first,
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('studio-draft-point')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('studio-draft-exact')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
      await tester.pumpAndSettle();
      for (final point in [
        Offset(canvas.right - 38, canvas.center.dy - 60),
        Offset(canvas.left + 38, canvas.center.dy - 60),
      ]) {
        await tester.tapAt(point);
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('studio-opening-finish')));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(save).onPressed, isNotNull);
      final library = ArchitectDecorativeLibraryService.instance;
      await tester.tap(save);
      await tester.pumpAndSettle();
      final profile = library.customTemplates.last;
      expect(profile.width, greaterThan(1));
      expect(profile.spanLength, profile.width);
      expect(ArchitectDecorativeGeometry.buildLocalMesh(profile), isNotEmpty);
      expect(tester.takeException(), isNull);
    });

    test('New libraries contain only saved custom profiles', () async {
      SharedPreferences.setMockInitialValues({});
      final library = ArchitectDecorativeLibraryService.forTesting();
      addTearDown(library.dispose);
      await library.init();
      expect(library.customTemplates, isEmpty);
      final saved = await library.saveTemplate(sampleProfile, asNew: true);
      expect(library.customTemplates.single.id, saved.id);
      final restored = ArchitectDecorativeElement.fromJson(saved.toJson());
      expect(restored.frontPolygon, saved.frontPolygon);
      expect(restored.sidePolygon, saved.sidePolygon);
      expect(ArchitectDecorativeGeometry.buildLocalMesh(restored), isNotEmpty);
      final expanded = restored.withOutline(const [
        Offset(-.5, -.2),
        Offset(2, -.2),
        Offset(2, .4),
        Offset(-.5, .4),
      ], front: true);
      expect(expanded.origin, const Offset(-.5, 0));
      expect(expanded.baseOffset, -.2);
      expect(expanded.width, 2.5);
      expect(expanded.spanLength, 2.5);
      expect(expanded.height, closeTo(.6, 1e-8));
      expect(expanded.sideBounds.bottom, closeTo(.6, 1e-8));
    });

    test(
      'front transforms preserve the solid and persist in model coordinates',
      () {
        final element = ArchitectDecorativeElement.fromFacadeContour(
          id: 'asymmetric',
          contour: const [Offset.zero, Offset(2, 0), Offset(0, 1)],
          origin: Offset.zero,
          tangent: const Offset(1, 0),
          normal: const Offset(0, 1),
          baseOffset: 3,
        );
        final rotated = element.rotatedOnFront(math.pi / 2);
        final mirrored = rotated.mirroredOnFront(verticalAxis: true);
        final restored = ArchitectDecorativeElement.fromJson(mirrored.toJson());
        expect(restored.frontMirrored, isTrue);
        expect(restored.frontRotation, closeTo(3 * math.pi / 2, 1e-8));
        final mesh = ArchitectDecorativeGeometry.buildLocalMesh(restored);
        expect(
          mesh.length,
          ArchitectDecorativeGeometry.buildLocalMesh(element).length,
        );
        final bounds = ArchitectDecorativeGeometry.viewBounds(
          sampleProject().activeStorey,
          restored,
          Offset.zero,
          const Offset(1, 0),
        );
        expect(bounds.width, closeTo(1, 1e-6));
        expect(bounds.height, closeTo(2, 1e-6));
        expect(bounds.center.dx, closeTo(1, 1e-6));
        expect(bounds.center.dy, closeTo(3.5, 1e-6));
      },
    );

    testWidgets(
      'Phone Studio edits outer and opening contours with shared tools',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 740);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        SharedPreferences.setMockInitialValues({});
        final initial = ArchitectDecorativeElement.fromFacadeContour(
          id: 'studio-edge',
          contour: const [
            Offset.zero,
            Offset(2, 0),
            Offset(2, 1.5),
            Offset(0, 1.5),
          ],
          origin: Offset.zero,
          tangent: const Offset(1, 0),
          normal: const Offset(0, 1),
          baseOffset: 0,
        );
        ArchitectDecorativeElement? result;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DecorativeEditorScreen(
                          initialElement: initial,
                          editingPlacedElement: true,
                        ),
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
        final canvas = tester.getRect(
          find.byKey(const ValueKey('studio-contour-front')),
        );
        final availWidth = math.max(100.0, canvas.width - 88);
        final availHeight = math.max(100.0, canvas.height - 136);
        final scale = math.min(availWidth / 2, availHeight / 1.5);
        final edge = Offset(
          canvas.center.dx + scale,
          canvas.top + 44 + availHeight / 2,
        );
        await tester.tapAt(edge);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Add point'), findsOneWidget);
        await tester.dragFrom(
          edge + const Offset(36, 0),
          Offset(-.5 * scale, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('bim-number-key-5')));
        await tester.tap(find.byKey(const ValueKey('bim-number-key-0')));
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await tester.pumpAndSettle();

        final origin = Offset(
          canvas.center.dx - scale,
          canvas.top + 44 + (availHeight + 1.5 * scale) / 2,
        );
        Offset screen(Offset point) =>
            origin + Offset(point.dx * scale, -point.dy * scale);
        final openings = find.byKey(const ValueKey('studio-hole-mode-front'));
        final actions = find.byKey(const ValueKey('studio-contour-actions'));
        await tester.tap(openings);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Polygon'));
        await tester.pumpAndSettle();
        for (final p in const [
          Offset(.32, .35),
          Offset(1.05, .37),
          Offset(.95, 1.06),
          Offset(.42, .94),
        ]) {
          await tester.tapAt(screen(p));
          await tester.pump();
        }
        await tester.tap(find.byKey(const ValueKey('studio-opening-finish')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('studio-chamfer')));
        await tester.pumpAndSettle();
        final applyCorner = find.byKey(const ValueKey('wall-end'));
        for (var i = 0; i < 4; i++) {
          await tester.tap(find.byKey(const ValueKey('wall-key-9')));
          await tester.pump();
        }
        await tester.tap(applyCorner);
        await tester.pumpAndSettle();
        expect(applyCorner, findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('studio-chamfer')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wall-end')));
        await tester.pumpAndSettle();

        // The selected opening has its own grips and exact offset.
        final edgeMid = screen(const Offset(.68, .35));
        await tester.tapAt(edgeMid);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Add point'), findsOneWidget);
        await tester.dragFrom(
          edgeMid + const Offset(0, 36),
          Offset(0, -.18 * scale),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await tester.pumpAndSettle();

        Future<void> startRectangle() async {
          await tester.tap(openings);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Rectangle'));
          await tester.pumpAndSettle();
        }

        await startRectangle();
        await tester.tapAt(screen(const Offset(.58, .62)));
        await tester.pump();
        await tester.tapAt(screen(const Offset(.78, .78)));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Keep the opening inside the element, without touching its boundary or another opening.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Cancel'));
        await tester.pumpAndSettle();

        await startRectangle();
        await tester.tapAt(screen(const Offset(1.14, .45)));
        await tester.pump();
        await tester.tapAt(screen(const Offset(1.37, .82)));
        await tester.pumpAndSettle();
        await tester.tap(actions);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete opening'));
        await tester.pumpAndSettle();

        await tester.tapAt(screen(Offset.zero));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('studio-fillet')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wall-end')));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Zoom out'));
        await tester.pumpAndSettle();
        final zoomCenter = Offset(
          canvas.center.dx,
          canvas.top + 44 + availHeight / 2,
        );
        final rightEdge =
            zoomCenter + (screen(const Offset(1.5, .75)) - zoomCenter) / 1.4;
        await tester.tapAt(rightEdge);
        await tester.pumpAndSettle();
        await tester.dragFrom(
          rightEdge + const Offset(36, 0),
          Offset(.65 * scale / 1.4, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('bim-number-key-6')));
        await tester.tap(find.byKey(const ValueKey('bim-number-key-5')));
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('decorative-studio-apply')));
        await tester.pumpAndSettle();
        final library = ArchitectDecorativeLibraryService.instance;
        final before = library.customTemplates.length;
        await tester.tap(find.byKey(const ValueKey('decorative-save-new')));
        await tester.pumpAndSettle();
        expect(library.customTemplates, hasLength(before + 1));
        expect(library.customTemplates.last.id, isNot(initial.id));
        await tester.tap(find.byKey(const ValueKey('decorative-studio-apply')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('decorative-save-overwrite')),
        );
        await tester.pumpAndSettle();
        expect(result!.id, initial.id);
        expect(result!.frontBounds.left, closeTo(0, 1e-8));
        expect(result!.frontBounds.right, closeTo(2.15, .01));
        expect(result!.spanLength, closeTo(2.15, .01));
        expect(result!.frontPolygon.length, greaterThan(4));
        expect(result!.frontHoles.single, hasLength(10));
        expect(
          result!.frontHoles.single.map((p) => p.dy).reduce(math.min),
          greaterThan(.35),
        );
        expect(result!.sidePolygon, initial.sidePolygon);
        expect(tester.takeException(), isNull);
      },
    );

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

        final frameOpenings = ArchitectDecorativeGeometry.frontOpeningsForCut(
          created.element,
        );
        expect(frameOpenings, hasLength(1));
        final withCut = created.element.copyWith(
          frontHoles: [
            ...frameOpenings,
            const [
              Offset(.02, .02),
              Offset(.07, .02),
              Offset(.07, .07),
              Offset(.02, .07),
            ],
          ],
        );
        final cutPath = ArchitectDecorativeGeometry.frontPath(withCut);
        expect(cutPath.contains(const Offset(.6, .6)), isFalse);
        expect(cutPath.contains(const Offset(.045, .045)), isFalse);
        expect(cutPath.contains(const Offset(.09, .09)), isTrue);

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
        final bracket = sampleProfile;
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

      final preset = sampleProfile;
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
