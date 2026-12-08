import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elevation.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_section.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/rendering/architect_elevation_markers.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/services/architect_view_placement.dart';
import 'package:kotoview/src/features/architect/widgets/architect_workspace_view_placement.dart';
import 'package:kotoview/src/features/architect/widgets/architect_north_symbol_dialog.dart';
import 'architect_editing_test.dart' as editing;
import 'architect_workspace_interaction_test.dart' as workspace;
import 'architect_tool_test_helper.dart' as tools;
import 'architect_elevation_ui_test.dart' as qa;
import 'package:kotoview/src/features/architect/screens/architect_workspace_screen.dart';

Future<void> headerNew(WidgetTester tester, String type) async {
  await tester.tap(find.byKey(ValueKey('architect-view-$type')));
  await tester.pumpAndSettle();
  await tester.tap(
    find.byWidgetPredicate(
      (w) => w is PopupMenuItem<String> && w.value == 'new',
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(qa.loadQaFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final type in ['section', 'elevation']) {
    for (final header in [true, false]) {
      for (final side in [1, -1]) {
        testWidgets(
          '$type from ${header ? 'header' : 'Views'} waits for arrow $side and commits once',
          (tester) async {
            final model = workspace.commands();
            addTearDown(model.dispose);
            await workspace.open(tester, model);
            if (header) {
              await headerNew(tester, type);
            } else {
              await tools.choose(
                tester,
                type == 'section'
                    ? Icons.splitscreen_outlined
                    : Icons.apartment,
              );
              await tester.pumpAndSettle();
            }
            expect(
              workspace.overlay(tester).activeTool,
              type == 'section'
                  ? ArchitectTool.section
                  : ArchitectTool.elevation,
            );
            expect(find.byType(ArchitectWorkspaceViewPlacement), findsNothing);
            workspace.camera(tester).fit(const Rect.fromLTRB(-4, -4, 8, 6));
            await tester.pumpAndSettle();
            await workspace.wallTap(tester, const Offset(-1, 0));
            await workspace.wallTap(tester, const Offset(5, 0));
            await tester.pumpAndSettle();
            expect(model.project.sections, isEmpty);
            expect(model.project.elevations, isEmpty);
            expect(model.canUndo, isFalse);
            final positive = find.byKey(
              const ValueKey('architect-view-direction-positive'),
            );
            final negative = find.byKey(
              const ValueKey('architect-view-direction-negative'),
            );
            expect(positive.hitTestable(), findsOneWidget);
            expect(negative.hitTestable(), findsOneWidget);
            // An arbitrary third point no longer picks an implicit depth or side.
            await workspace.wallTap(tester, const Offset(0, 2));
            expect(model.project.sections, isEmpty);
            expect(model.project.elevations, isEmpty);
            await tester.tap(side == 1 ? positive : negative);
            await tester.pumpAndSettle();
            final direction = type == 'section'
                ? model.project.sections.single.viewDirection
                : model.project.elevations.single.viewDirection;
            expect(direction.dx, closeTo(0, 1e-8));
            expect(direction.dy, closeTo(side.toDouble(), 1e-8));
            expect(
              type == 'section'
                  ? model.project.sections.single.viewDepth
                  : model.project.elevations.single.viewDepth,
              isNull,
            );
            if (type == 'section') {
              final saved = ArchitectProject.fromJson(model.project.toJson());
              expect(saved.sections.single.marker, 'A');
              expect(saved.sections.single.name, 'Section A-A');
            }
            expect(
              find.byKey(const ValueKey('architect-view-direction-positive')),
              findsNothing,
            );
            model.undo();
            await tester.pumpAndSettle();
            expect(model.project.sections, isEmpty);
            expect(model.project.elevations, isEmpty);
            model.redo();
            await tester.pumpAndSettle();
            expect(
              type == 'section'
                  ? model.project.sections.length
                  : model.project.elevations.length,
              1,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  for (final locale in ['bg', 'en']) {
    testWidgets(
      'Phone $locale edge placement keeps both arrows reachable; cancellation is clean',
      (tester) async {
        final model = workspace.commands();
        addTearDown(model.dispose);
        await qa.phone(tester);
        tester.view.physicalSize = const Size(320, 740);
        final capture = GlobalKey();
        await tester.pumpWidget(
          qa.host(
            ArchitectWorkspaceScreen(commandController: model),
            locale,
            capture,
          ),
        );
        await tester.pumpAndSettle();
        await headerNew(tester, 'section');
        workspace.camera(tester).fit(const Rect.fromLTRB(-4, -4, 8, 6));
        await tester.pumpAndSettle();
        await workspace.wallTap(tester, const Offset(-1, -3));
        await workspace.wallTap(tester, const Offset(5, -3));
        await tester.pumpAndSettle();
        for (final side in ['positive', 'negative']) {
          expect(
            find
                .byKey(ValueKey('architect-view-direction-$side'))
                .hitTestable(),
            findsOneWidget,
          );
        }
        await qa.capturePhone(tester, capture, 'marker-direction-$locale');
        await tester.tap(
          find.byKey(const ValueKey('architect-view-direction-cancel')),
        );
        await tester.pumpAndSettle();
        expect(model.project.sections, isEmpty);
        expect(model.canUndo, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test(
    'Selected section and facade outlines follow open jogged lines rather than bounding boxes',
    () {
      final model = workspace.commands();
      addTearDown(model.dispose);
      final project = model.project.copyWith(
        sections: [
          const ArchitectSection(
            id: 'cut',
            start: Offset.zero,
            end: Offset(4, 3),
            steps: [Offset(2, 1)],
          ),
        ],
        elevations: [
          const ArchitectElevation(
            id: 'facade',
            start: Offset.zero,
            end: Offset(4, 3),
            steps: [Offset(2, 1)],
          ),
        ],
      );
      for (final id in ['cut', 'facade']) {
        final metrics = ArchitectSelection.outline(
          project,
          id,
        ).computeMetrics().toList();
        expect(metrics, hasLength(1));
        expect(metrics.single.isClosed, isFalse);
        expect(metrics.single.length, closeTo(6, 1e-6));
      }
    },
  );

  test('Ordinary marker selection does not paint a depth box', () async {
    final model = workspace.commands();
    addTearDown(model.dispose);
    final project = model.project.copyWith(
      sections: [
        const ArchitectSection(
          id: 'cut',
          start: Offset.zero,
          end: Offset(4, 0),
          viewDepth: 2,
        ),
      ],
      elevations: [
        const ArchitectElevation(
          id: 'facade',
          start: Offset.zero,
          end: Offset(4, 0),
          viewDepth: 2,
        ),
      ],
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..translate(20, 70)
      ..scale(30);
    drawArchitectElevationMarkers(
      canvas,
      project,
      30,
      Colors.black,
      lookupAppLocalizations(const Locale('en')),
      selectedIds: {'cut', 'facade'},
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(200, 200);
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    expect(rgba!.getUint8((130 * 200 + 80) * 4 + 3), 0);
    image.dispose();
    picture.dispose();
  });

  testWidgets(
    'Section placement on floor plan snaps directly onto overhead roof ridge line',
    (tester) async {
      final model = workspace.commands();
      addTearDown(model.dispose);
      final ground = model.project.activeStorey;
      // Angled gable ridge from (0, 1) to (6, 3) (not aligned to 0/15/45/90 deg).
      final roofStorey = ArchitectStorey(
        id: 'roof-storey',
        name: 'Roof',
        elevation: 3.0,
        isRoof: true,
        roofs: [
          ArchitectRoofPlane(
            id: 'roof-a',
            storeyId: 'roof-storey',
            points: const [
              Offset(0, -2),
              Offset(6, 0),
              Offset(6, 3),
              Offset(0, 1),
            ],
            eavesEdgeIndex: 0,
            slopeDegrees: 30,
          ),
          ArchitectRoofPlane(
            id: 'roof-b',
            storeyId: 'roof-storey',
            points: const [
              Offset(6, 6),
              Offset(0, 4),
              Offset(0, 1),
              Offset(6, 3),
            ],
            eavesEdgeIndex: 0,
            slopeDegrees: 30,
          ),
        ],
      );
      model.commit(
        model.project.copyWith(
          storeys: [ground, roofStorey],
          activeStoreyId: ground.id,
        ),
      );
      await workspace.open(tester, model);
      await headerNew(tester, 'section');
      workspace.camera(tester).fit(const Rect.fromLTRB(-2, -3, 8, 7));
      await tester.pumpAndSettle();

      // Tap near (1, 1.333) and (5, 2.667) slightly off the ridge line.
      await workspace.wallTap(tester, const Offset(1.0, 1.3333 + 0.06));
      await workspace.wallTap(tester, const Offset(5.0, 2.6667 - 0.06));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('architect-view-direction-positive')),
      );
      await tester.pumpAndSettle();

      expect(model.project.sections, hasLength(1));
      final sec = model.project.sections.single;
      // Distance from point p to ridge line through (0, 1) -> (6, 3):
      // Line normal is (-2, 6) / sqrt(40).
      double distToRidge(Offset p) {
        final v = p - const Offset(0, 1);
        final cross = (v.dx * 2 - v.dy * 6).abs();
        return cross / 6.324555320336759;
      }

      expect(distToRidge(sec.start), lessThan(1e-3));
      expect(distToRidge(sec.end), lessThan(1e-3));
      final previewStart = ArchitectViewPlacement.snapStart(
        model.project, const Offset(1, 1.39), .1, followRidge: true,
      );
      final previewEnd = ArchitectViewPlacement.snapEnd(
        model.project, previewStart, const Offset(7.5, 3.55),
        ridgeTolerance: .1,
      );
      expect(distToRidge(previewStart), lessThan(1e-6));
      expect(distToRidge(previewEnd), lessThan(1e-6));
      expect(previewEnd.dx, greaterThan(7.4));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Section placement on roof plan extends cleanly along angled ridge line',
    (tester) async {
      final model = workspace.commands();
      addTearDown(model.dispose);
      final ground = model.project.activeStorey;
      final roofStorey = ArchitectStorey(
        id: 'roof-storey',
        name: 'Roof',
        elevation: 3.0,
        isRoof: true,
        roofs: [
          ArchitectRoofPlane(
            id: 'roof-a',
            storeyId: 'roof-storey',
            points: const [
              Offset(0, -2),
              Offset(6, 0),
              Offset(6, 3),
              Offset(0, 1),
            ],
            eavesEdgeIndex: 0,
            slopeDegrees: 30,
          ),
          ArchitectRoofPlane(
            id: 'roof-b',
            storeyId: 'roof-storey',
            points: const [
              Offset(6, 6),
              Offset(0, 4),
              Offset(0, 1),
              Offset(6, 3),
            ],
            eavesEdgeIndex: 0,
            slopeDegrees: 30,
          ),
        ],
      );
      model.commit(
        model.project.copyWith(
          storeys: [ground, roofStorey],
          activeStoreyId: roofStorey.id,
        ),
      );
      await workspace.open(tester, model);
      await headerNew(tester, 'section');
      workspace.camera(tester).fit(const Rect.fromLTRB(-3, -3, 9, 7));
      await tester.pumpAndSettle();

      // Start on ridge endpoint (0, 1) and extend past (6, 3) to (7.5, 3.5).
      await workspace.wallTap(tester, const Offset(0.03, 1.02));
      await workspace.wallTap(tester, const Offset(7.5, 3.53));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('architect-view-direction-negative')),
      );
      await tester.pumpAndSettle();

      expect(model.project.sections, hasLength(1));
      final sec = model.project.sections.single;
      double distToRidge(Offset p) {
        final v = p - const Offset(0, 1);
        final cross = (v.dx * 2 - v.dy * 6).abs();
        return cross / 6.324555320336759;
      }

      expect((sec.end - const Offset(0, 1)).distance, lessThan(1e-3));
      expect(distToRidge(sec.start), lessThan(1e-3));
      expect(sec.start.dx, greaterThan(7.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Moving a parallel section snaps its entire line to the ridge', (
    tester,
  ) async {
    final model = workspace.commands();
    addTearDown(model.dispose);
    final ground = model.project.activeStorey;
    const ridgeStart = Offset(0, 1);
    const ridgeEnd = Offset(6, 3);
    final side = ridgeEnd - ridgeStart;
    final axis = side / side.distance;
    final normal = Offset(-axis.dy, axis.dx);
    final roof = ArchitectStorey(
      id: 'roof',
      name: 'Roof',
      elevation: 3,
      isRoof: true,
      roofs: [
        ArchitectRoofPlane(
          id: 'slope',
          storeyId: 'roof',
          points: const [Offset(0, -2), Offset(6, 0), ridgeEnd, ridgeStart],
          slopeDegrees: 30,
        ),
      ],
    );
    final initial = ArchitectSection(
      id: 'cut',
      start: ridgeStart - axis + normal * .28,
      end: ridgeEnd + axis + normal * .28,
      viewDepth: 3.5,
    );
    model.restore(
      model.project.copyWith(storeys: [ground, roof], sections: [initial]),
    );
    await workspace.open(tester, model);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await editing.ensureSelectionTool(tester);
    await tools.setMagnetic(tester, true);
    workspace.camera(tester).fit(const Rect.fromLTRB(-3, -3, 9, 7));
    await tester.pumpAndSettle();
    await workspace.wallTap(tester, (initial.start + initial.end) / 2);
    await tester.pumpAndSettle();
    expect(workspace.overlay(tester).selectedElementId, initial.id);
    await tools.selectionAction(tester, 'architect-selection-move');

    // The picked base is off the marker and roof. The moved line comes close
    // to the ridge even though neither endpoint or pointer is near the ridge.
    const base = Offset(-1, 5);
    await workspace.wallTap(tester, base);
    await workspace.wallTap(tester, base - normal * .22 + axis * .14);
    final drag = workspace.overlay(tester).dragController!;
    final expectedDelta = axis * .14 - normal * .28;
    expect(drag.magneticGuides, hasLength(1));
    expect((drag.deltaModel! - expectedDelta).distance, lessThan(1e-8));
    expect(model.project.sections.single.toJson(), initial.toJson());
    await editing.acceptGeometryCommand(tester);

    final moved = model.project.sections.single;
    expect(
      (moved.start - initial.start - expectedDelta).distance,
      lessThan(1e-8),
    );
    expect((moved.end - initial.end - expectedDelta).distance, lessThan(1e-8));
    expect(moved.viewDepth, initial.viewDepth);
    expect(
      ArchitectProject.fromJson(
        model.project.toJson(),
      ).sections.single.toJson(),
      moved.toJson(),
    );
    expect(model.undoCount, 1);
    model.undo();
    expect(model.project.sections.single.toJson(), initial.toJson());
    expect(tester.takeException(), isNull);
  });

  testWidgets('North context edits, moves and precisely drags the same symbol', (
    tester,
  ) async {
    final model = workspace.commands();
    addTearDown(model.dispose);
    const original = ArchitectNorthSymbol(position: Offset(-2, 2));
    model.replaceView(model.project.copyWith(northSymbol: original));
    await workspace.open(tester, model);
    workspace.camera(tester).fit(const Rect.fromLTRB(-4, -4, 9, 8));
    await tester.pumpAndSettle();
    Future<void> pick(ArchitectNorthAction action, {bool hold = false}) async {
      final position = workspace.screen(tester, model.project.northSymbol!.position);
      if (hold) {
        final gesture = await tester.startGesture(position);
        await tester.pump(const Duration(milliseconds: 750));
        await gesture.up();
      } else {
        await tester.tapAt(position);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byWidgetPredicate(
        (widget) => widget is PopupMenuItem<ArchitectNorthAction> &&
            widget.value == action,
      ));
      await tester.pumpAndSettle();
    }

    await pick(ArchitectNorthAction.properties, hold: true);
    await tester.tap(find.byKey(const ValueKey('architect-north-template')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diamond').last);
    await tester.enterText(find.byKey(const ValueKey('architect-north-scale')), '1.5');
    await tester.tap(find.byKey(const ValueKey('architect-north-save')));
    await tester.pumpAndSettle();
    expect(model.project.northSymbol!.template, ArchitectNorthTemplate.diamond);
    expect(model.project.northSymbol!.scale, 1.5);

    await pick(ArchitectNorthAction.move);
    const moved = Offset(1, 3);
    await workspace.wallTap(tester, moved);
    await tester.pumpAndSettle();
    expect((model.project.northSymbol!.position - moved).distance, lessThan(1e-6));

    await pick(ArchitectNorthAction.drag);
    await workspace.wallTap(tester, moved);
    await tester.pumpAndSettle();
    const precise = Offset(4, 4);
    await workspace.wallTap(tester, precise);
    await tester.pumpAndSettle();
    final apply = find.descendant(
      of: find.byKey(const ValueKey('architect-drag-command-overlay')),
      matching: find.byKey(const ValueKey('architect-command-apply')),
    );
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect((model.project.northSymbol!.position - precise).distance, lessThan(1e-6));
    expect(model.project.northSymbol!.scale, 1.5);
    expect(model.undoCount, 3);
    final persisted = ArchitectProject.fromJson(model.project.toJson()).northSymbol!;
    expect(persisted.toJson(), model.project.northSymbol!.toJson());
    model.undo();
    expect((model.project.northSymbol!.position - moved).distance, lessThan(1e-6));
  });

  test('Section, elevation, and north arrows draw with lines and no solid fill', () {
    final project = ArchitectProject.starterWithCatalog(
      name: 'Marker Lines',
      storeyCount: 1,
    ).copyWith(
      sections: const [
        ArchitectSection(
          id: 's1',
          start: Offset(0, 0),
          end: Offset(4, 0),
          name: 'Разрез D-D',
        ),
        ArchitectSection(
          id: 's2',
          start: Offset(0, 2),
          end: Offset(4, 2),
          marker: 'A',
          name: 'Custom section title',
        ),
      ],
      elevations: const [
        ArchitectElevation(
          id: 'e1',
          start: Offset(0, 3),
          end: Offset(4, 3),
          viewDepth: 2,
        ),
      ],
      northSymbol: const ArchitectNorthSymbol(position: Offset(6, 2), angle: 0),
    );
    final canvas = ArchitectVectorCanvas();
    drawArchitectElevationMarkers(
      canvas,
      project,
      100,
      Colors.black,
      lookupAppLocalizations(const Locale('en')),
    );
    final nonKnockoutFills = canvas.operations
        .whereType<ArchitectVectorPath>()
        .where((op) => op.fill && !op.knockout)
        .toList();
    expect(nonKnockoutFills, isEmpty);
    expect(canvas.operations.whereType<ArchitectVectorPath>(), isNotEmpty);
    final sectionLine = canvas.operations.whereType<ArchitectVectorPath>()
        .singleWhere((op) => op.sources.contains('s1') && op.lineType == 'DASHED');
    expect(sectionLine.dashPattern, hasLength(2));
    expect(sectionLine.width, closeTo(.015, 1e-9));
    for (final (id, marker, y) in [('s1', 'D', 0.0), ('s2', 'A', 2.0)]) {
      final labels = canvas.operations
          .whereType<ArchitectVectorText>()
          .where((text) => text.sources.contains(id))
          .toList();
      expect(labels.map((label) => label.text), [marker, marker]);
      expect(labels.first.bounds.center.dx, closeTo(0, .03));
      expect(labels.last.bounds.center.dx, closeTo(4, .03));
      expect(labels.every((label) => label.bounds.top > y + .18), isTrue);
    }
  });
}
