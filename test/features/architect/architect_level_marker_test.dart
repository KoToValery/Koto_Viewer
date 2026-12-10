import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_elements.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_slab_assembly.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/services/architect_landscape_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_marquee_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_plan_level.dart';
import 'package:kotoview/src/features/architect/rendering/architect_elements_painter_helper.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_element_tool.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/services/architect_selection_candidates.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_candidate_picker.dart';
import 'package:kotoview/src/features/architect/widgets/architect_level_symbol_bar.dart';
import 'package:kotoview/src/features/architect/widgets/architect_property_number_field.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_catalog.dart';
import 'architect_editing_test.dart' as editing;
import 'architect_tool_test_helper.dart' as tool_ui;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectProject _projectWith(ArchitectStorey storey) => ArchitectProject(
  id: 'p',
  name: 'Project',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: storey.id,
  storeys: [storey],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Plan elevation follows the local finished surface and skips openings',
    () {
      const beam = ArchitectBeam(
        id: 'beam',
        startPoint: Offset(0, 1),
        endPoint: Offset(8, 1),
        baseOffset: .3,
        slopeDegrees: 5,
      );
      final project =
          _projectWith(
            const ArchitectStorey(
              id: 's',
              name: 'Floor',
              elevation: 3,
              slabs: [
                ArchitectSlab(
                  id: 'slab',
                  finishedFloorOffset: .8,
                  assemblyId: 'finish',
                  slopeDirection: 0,
                  polygon: [
                    Offset(0, 0),
                    Offset(8, 0),
                    Offset(8, 6),
                    Offset(0, 6),
                  ],
                  holes: [
                    [Offset(3, 3), Offset(5, 3), Offset(5, 5), Offset(3, 5)],
                  ],
                ),
              ],
              beams: [beam],
            ),
          ).copyWith(
            slabAssemblies: const [
              ArchitectSlabAssembly(
                id: 'finish',
                usage: SlabUsage.intermediate,
                above: [
                  ArchitectSlabLayer(
                    id: 'fall',
                    material: SlabMaterial.screed,
                    role: SlabLayerRole.finish,
                    thickness: .10,
                    slopePercent: 2,
                  ),
                ],
              ),
            ],
          );
      expect(
        ArchitectPlanLevel.elevationAt(project, const Offset(2, 2)),
        closeTo(3.92, 1e-8),
      );
      expect(
        ArchitectPlanLevel.elevationAt(project, const Offset(7, 2)),
        closeTo(3.82, 1e-8),
      );
      expect(ArchitectPlanLevel.elevationAt(project, const Offset(4, 4)), 3);
      expect(
        ArchitectPlanLevel.elevationAt(project, const Offset(4, 1)),
        closeTo(3.88, 1e-8),
      );
    },
  );

  test(
    'Plan marker draws the absolute level underneath and includes it in hits',
    () {
      const marker = ArchitectElevationMarker(
        id: 'level',
        position: Offset.zero,
        elevation: -.25,
      );
      const storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        slabs: [
          ArchitectSlab(
            id: 'slab',
            polygon: [Offset(-2, -2), Offset(.1, -2), Offset(.1, 2), Offset(-2, 2)],
            finishedFloorOffset: -.25,
          ),
        ],
        elevationMarkers: [marker],
      );
      final base = _projectWith(storey);
      final project = base.copyWith(
        existingTerrain: const ArchitectTerrainSurface(datumElevation: 542.5),
      );
      List<ArchitectVectorText> labels(ArchitectProject project, String view) {
        final canvas = ArchitectVectorCanvas();
        ArchitectTextScope(project.document, view, 100, 40).run(() {
          ArchitectElementsPainterHelper.drawElevationMarkers(
            canvas: canvas,
            storey: storey,
            zoomScale: 40,
            project: project,
          );
        });
        return canvas.operations.whereType<ArchitectVectorText>().toList();
      }

      final planLabels = labels(project, 'plan:s');
      expect(planLabels.map((t) => t.text), ['−0.25', '542.25']);
      expect(
        planLabels.last.position.dy,
        greaterThan(planLabels.first.position.dy),
      );
      expect(labels(base, 'plan:s').map((t) => t.text), ['−0.25']);
      expect(labels(project, 'section:s').map((t) => t.text), ['−0.25']);
      final movedFloor = project.updateActiveStorey(storey.copyWith(
        slabs: [storey.slabs.single.copyWith(finishedFloorOffset: .8)],
      ));
      expect(labels(movedFloor, 'plan:s').map((t) => t.text), ['+0.80', '543.30']);
      expect(labels(movedFloor, 'section:s').map((t) => t.text), ['−0.25']);
      const absoluteLabelPoint = Offset(.25, .10);
      bool hit(ArchitectProject project) =>
          ArchitectElementsPainterHelper.hitTestElevationMarker(
            marker,
            absoluteLabelPoint,
            storey: storey,
            project: project,
            renderScale: 40,
          );
      expect(hit(project), isTrue);
      expect(hit(base), isFalse);

      Set<String> marquee(ArchitectProject project) =>
          ArchitectMarqueeTool.evaluateSelection(
            project: project,
            storey: storey,
            polygon: const [
              Offset(.22, .08), Offset(.28, .08),
              Offset(.28, .13), Offset(.22, .13),
            ],
          );
      expect(marquee(project), {marker.id});
      expect(marquee(base), isEmpty);

      final selectedCanvas = ArchitectVectorCanvas();
      Architect2dPainter(
        project: project,
        activeTool: ArchitectTool.select,
        layer: ArchitectPaintLayer.interaction,
        selectedElementId: marker.id,
        zoomScale: 40,
      ).paint(selectedCanvas, const Size(400, 400));
      expect(
        selectedCanvas.operations.whereType<ArchitectVectorText>().map(
          (t) => t.text,
        ),
        containsAll(['−0.25', '542.25']),
      );

      final atSeaLevel = ArchitectLandscapeTool.updateSurfaceDatum(
        base,
        state: ArchitectTerrainState.existing,
        newDatum: 0,
      );
      expect(base.absoluteLevelDatum, isNull);
      expect(
        ArchitectProject.fromJson(atSeaLevel.toJson()).absoluteLevelDatum,
        0,
      );
    },
  );

  group('Level marker symbols, closer label, and hit-testing', () {
    test('Facade absolute text follows the datum and respects the zero default', () {
      const zero = ArchitectElevationMarker(
        id: 'zero', position: Offset.zero, elevation: 0,
        symbol: ArchitectLevelSymbol.elevationVertical,
      );
      final upper = zero.copyWith(id: 'upper', elevation: 2);
      final project = _projectWith(const ArchitectStorey(id: 'view:facade', name: ''))
          .copyWith(existingTerrain: const ArchitectTerrainSurface(datumElevation: 542.5));
      List<ArchitectVectorText> labels(ArchitectProject project, ArchitectElevationMarker marker,
          {String view = 'elevation:facade'}) {
        final canvas = ArchitectVectorCanvas();
        ArchitectTextScope(project.document, view, 100, 40).run(() {
          ArchitectElementsPainterHelper.drawElevationMarkers(
            canvas: canvas,
            storey: project.activeStorey.copyWith(elevationMarkers: [marker]),
            zoomScale: 40,
            project: project,
          );
        });
        return canvas.operations.whereType<ArchitectVectorText>().toList();
      }

      final zeroLabels = labels(project, zero);
      expect(zeroLabels, hasLength(2));
      expect(zeroLabels.last.text, '542.50');
      expect(zeroLabels.last.position.dy, greaterThan(zeroLabels.first.position.dy));
      expect(labels(project, zero, view: 'section:cut'), hasLength(1));
      expect(labels(project, upper), hasLength(1));
      final enabled = upper.copyWith(showAbsoluteElevation: true);
      expect(labels(project, enabled).last.text, '544.50');
      final nextDatum = project.copyWith(
        existingTerrain: const ArchitectTerrainSurface(datumElevation: 600),
      );
      expect(labels(nextDatum, enabled).last.text, '602.00');
      final disabled = ArchitectElevationMarker.fromJson(
        zero.copyWith(showAbsoluteElevation: false).toJson(),
      );
      expect(labels(project, disabled), hasLength(1));
    });

    test('Supports all predefined symbols in placement and JSON round-trip', () {
      final tool = ArchitectElementTool();
      var storey = const ArchitectStorey(id: 's', name: 'Ground');

      for (final symbol in ArchitectLevelSymbol.values) {
        final (nextStorey, placed) = tool.placeElevationMarker(
          storey: storey,
          point: Offset(symbol.index * 1.0, 2.0),
          elevation: 3.15,
          symbol: symbol,
        );
        storey = nextStorey;
        expect(placed.symbol, symbol);
        final restored = ArchitectElevationMarker.fromJson(placed.toJson());
        expect(restored.symbol, symbol);
        expect(restored.elevation, 3.15);
      }
      expect(storey.elevationMarkers, hasLength(ArchitectLevelSymbol.values.length));
    });

    test('vertical level signs draw the long stem and the selected fill', () {
      for (final (symbol, filled) in [
        (ArchitectLevelSymbol.elevationVertical, false),
        (ArchitectLevelSymbol.elevationVerticalFilled, true),
      ]) {
        final marker = ArchitectElevationMarker(
          id: 'level',
          position: const Offset(2, 1),
          elevation: 3,
          symbol: symbol,
        );
        final storey = ArchitectStorey(
          id: 'view:facade',
          name: '',
          elevationMarkers: [marker],
        );
        final canvas = ArchitectVectorCanvas();
        ArchitectElementsPainterHelper.drawElevationMarkers(
          canvas: canvas,
          storey: storey,
          zoomScale: 50,
        );
        final signs = canvas.operations.whereType<ArchitectVectorPath>();
        final stem = signs.singleWhere((op) {
          final bounds = op.path.getBounds();
          return bounds.width < 1e-6 && bounds.height > .5;
        });
        final bounds = stem.path.getBounds();
        expect(bounds.bottomCenter, marker.position);
        expect(signs.any((op) => op.fill), filled);
        final hitBounds = ArchitectElementsPainterHelper.elevationMarkerBounds(
          marker,
          storey: storey,
          zoomScale: 50,
        );
        expect(hitBounds.top, closeTo(bounds.top, .0001));
      }
    });

    test('Draws all predefined symbols cleanly without () for blank labels and places text closer', () {
      final markers = [
        for (var i = 0; i < ArchitectLevelSymbol.values.length; i++)
          ArchitectElevationMarker(
            id: 'm-$i',
            position: Offset(i * 3.0, 2.0),
            elevation: i == 0 ? 0.0 : 2.80,
            label: i == 1 ? '' : (i == 2 ? 'FFL' : null),
            symbol: ArchitectLevelSymbol.values[i],
          ),
      ];
      final storey = ArchitectStorey(
        id: 's',
        name: 'Floor',
        elevationMarkers: markers,
      );

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      ArchitectElementsPainterHelper.drawElevationMarkers(
        canvas: canvas,
        storey: storey,
        zoomScale: 40.0,
        selectedElementId: 'm-0',
      );
      recorder.endRecording().dispose();

      // Label placement stays compactly next to the symbol (closer than legacy 2*s/1.4*s).
      const bareMarker = ArchitectElevationMarker(
        id: 'bare',
        position: Offset.zero,
        elevation: 0.0,
        label: '',
        symbol: ArchitectLevelSymbol.plan,
      );
      const labeledMarker = ArchitectElevationMarker(
        id: 'labeled',
        position: Offset.zero,
        elevation: 0.0,
        label: 'FFL',
        symbol: ArchitectLevelSymbol.plan,
      );
      final bareBounds = ArchitectElementsPainterHelper.elevationMarkerBounds(
        bareMarker,
        storey: storey,
        zoomScale: 40.0,
      );
      final labeledBounds = ArchitectElementsPainterHelper.elevationMarkerBounds(
        labeledMarker,
        storey: storey,
        zoomScale: 40.0,
      );
      expect(labeledBounds.width, greaterThan(bareBounds.width));
      // Blank string label produces identical width to null label (no "()").
      final nullBounds = ArchitectElementsPainterHelper.elevationMarkerBounds(
        const ArchitectElevationMarker(
          id: 'null',
          position: Offset.zero,
          elevation: 0.0,
          symbol: ArchitectLevelSymbol.plan,
        ),
        storey: storey,
        zoomScale: 40.0,
      );
      expect(bareBounds.width, closeTo(nullBounds.width, 1e-6));
    });

    test('Hit-testing, selection bounds/outline, and candidate picking include both symbol and text label over slabs', () {
      const marker = ArchitectElevationMarker(
        id: 'elv-1',
        position: Offset(2.0, 2.0),
        elevation: 2.85,
        label: 'FFL',
        symbol: ArchitectLevelSymbol.quadrantTarget,
      );
      const slab = ArchitectSlab(
        id: 'slab-1',
        polygon: [Offset(0, 0), Offset(8, 0), Offset(8, 6), Offset(0, 6)],
      );
      final project = _projectWith(
        const ArchitectStorey(
          id: 's',
          name: 'Floor',
          slabs: [slab],
          elevationMarkers: [marker],
        ),
      );
      final tool = ArchitectElementTool();
      final bounds = ArchitectSelection.bounds(project, 'elv-1')!;
      final outline = ArchitectSelection.outline(
        project,
        'elv-1',
        renderScale: 40.0,
      );

      expect(bounds.contains(marker.position), isTrue);
      // Point over the text label area well to the right of marker.position
      final labelPoint = Offset(bounds.right - 0.15, bounds.top + bounds.height * 0.45);
      expect(labelPoint.dx - marker.position.dx, greaterThan(0.40));
      expect(outline.contains(labelPoint), isTrue);

      final hitsOnCenter = tool
          .hitTestElements(
            project.activeStorey,
            marker.position,
            40.0,
            annotationProject: project,
          )
          .toList();
      final hitsOnText = tool
          .hitTestElements(
            project.activeStorey,
            labelPoint,
            40.0,
            annotationProject: project,
          )
          .toList();
      expect(hitsOnCenter, contains('elv-1'));
      expect(hitsOnText, contains('elv-1'));

      final candidatesCenter = ArchitectSelectionCandidates.planHits(
        project,
        tool,
        marker.position,
        40.0,
        allowed: (_) => true,
      );
      final candidatesText = ArchitectSelectionCandidates.planHits(
        project,
        tool,
        labelPoint,
        40.0,
        allowed: (_) => true,
      );
      expect(candidatesCenter.first, 'elv-1');
      expect(candidatesText.first, 'elv-1');
    });

    test('SetArchitectElementProperties edits elevation, symbol, label (including clearing), units, and supports Undo', () {
      const marker = ArchitectElevationMarker(
        id: 'elv-1',
        position: Offset(2.0, 2.0),
        elevation: 0.0,
        label: 'Old',
        symbol: ArchitectLevelSymbol.automatic,
      );
      final controller = ArchitectCommandController(
        _projectWith(
          const ArchitectStorey(
            id: 's',
            name: 'Floor',
            elevationMarkers: [marker],
          ),
        ),
      );

      controller.execute(
        SetArchitectElementProperties(
          storeyId: 's',
          elementIds: const {'elv-1'},
          values: const {'elevation': 3.45},
          textValues: {
            'symbol': ArchitectLevelSymbol.halfFilledTriangle.name,
            'label': 'К. корниз',
            'levelUnits': ArchitectUnit.centimeters.name,
            'levelDecimals': '0',
          },
        ),
      );
      final updated = controller.project.activeStorey.elevationMarkers.single;
      expect(updated.elevation, 3.45);
      expect(updated.symbol, ArchitectLevelSymbol.halfFilledTriangle);
      expect(updated.label, 'К. корниз');
      expect(updated.units, ArchitectUnit.centimeters);
      expect(updated.decimals, 0);

      // Clearing label to blank stores null so empty parens never show.
      controller.execute(
        const SetArchitectElementProperties(
          storeyId: 's',
          elementIds: {'elv-1'},
          textValues: {'label': '   '},
        ),
      );
      expect(
        controller.project.activeStorey.elevationMarkers.single.label,
        isNull,
      );

      controller.undo();
      expect(
        controller.project.activeStorey.elevationMarkers.single.label,
        'К. корниз',
      );
    });
  });

  group('Level marker Properties dialog and Workspace interactions', () {
    testWidgets('Properties dialog lists all predefined symbols in Bulgarian', (
      tester,
    ) async {
      final project = _projectWith(
        const ArchitectStorey(
          id: 's',
          name: 'Етаж 1',
          elevationMarkers: [
            ArchitectElevationMarker(
              id: 'elv-1',
              position: Offset(2, 2),
              elevation: 0.0,
              symbol: ArchitectLevelSymbol.plan,
            ),
          ],
        ),
      );
      Map<String, String> savedTexts = {};

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('bg'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArchitectElementPropertiesDialog(
              project: project,
              elementIds: const {'elv-1'},
              onApply: (values, texts) {
                savedTexts = texts;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('План').first);
      await tester.pumpAndSettle();

      expect(find.byType(ArchitectLevelSymbolIcon), findsWidgets);
      expect(find.text('Плътен триъгълник'), findsWidgets);
      expect(find.text('Полуплътен триъгълник'), findsWidgets);
      expect(find.text('Кръг с квадранти'), findsWidgets);
      expect(find.text('Реперен ромб'), findsWidgets);

      await tester.tap(find.text('Реперен ромб').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
      await tester.pump();
      expect(savedTexts['symbol'], ArchitectLevelSymbol.diamond.name);
      expect(tester.takeException(), isNull);
    });

    testWidgets('facade properties save the symbol and absolute elevation preference', (
      tester,
    ) async {
      final project = _projectWith(
        const ArchitectStorey(
          id: 'view:facade',
          name: '',
          elevationMarkers: [
            ArchitectElevationMarker(id: 'level', position: Offset.zero, elevation: 0),
          ],
        ),
      );
      Map<String, String> patch = {};
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('bg'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArchitectElementPropertiesDialog(
              project: project,
              viewKey: 'elevation:facade',
              elementIds: const {'level'},
              onApply: (_, texts) {
                patch = texts;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Авто').first);
      await tester.pumpAndSettle();
      final icons = tester.widgetList<ArchitectLevelSymbolIcon>(
        find.byType(ArchitectLevelSymbolIcon),
      ).map((icon) => icon.symbol);
      expect(icons, containsAll([
        ArchitectLevelSymbol.elevationVertical,
        ArchitectLevelSymbol.elevationVerticalFilled,
      ]));
      await tester.tap(find.text('Вертикална линия, плътен').last);
      await tester.pumpAndSettle();
      final absolute = find.byKey(const ValueKey('architect-property-level-absolute'));
      expect(tester.widget<SwitchListTile>(absolute).value, isTrue);
      await tester.ensureVisible(absolute);
      await tester.tap(absolute);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-properties-save')));
      await tester.pump();
      expect(patch['symbol'], ArchitectLevelSymbol.elevationVerticalFilled.name);
      expect(patch['showAbsoluteElevation'], 'false');
      final next = SetArchitectElementProperties(
        storeyId: project.activeStoreyId,
        elementIds: const {'level'},
        textValues: patch,
      ).apply(project);
      expect(next.activeStorey.elevationMarkers.single.showAbsoluteElevation, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Level tool selects predefined symbol, places over slab, selects on text, edits properties, drags, and deletes',
      (tester) async {
        final model = editing.seeded(
          const ArchitectStorey(
            id: 's',
            name: 'Floor 1',
            slabs: [
              ArchitectSlab(
                id: 'slab-1',
                coreTopOffset: -.25,
                polygon: [
                  Offset(0, 0),
                  Offset(8, 0),
                  Offset(8, 6),
                  Offset(0, 6),
                ],
              ),
            ],
          ),
        );
        addTearDown(model.dispose);
        await workspace.open(tester, model);

        // Select Level tool -> floating symbol bar appears
        await tool_ui.chooseCategory(tester, ArchitectToolCategory.annotations);
        final levelBtn = find.byKey(const ValueKey('architect-tool-level'));
        await tester.ensureVisible(levelBtn);
        await tester.tap(levelBtn);
        await tester.pumpAndSettle();

        final targetSymBtn = find.byKey(
          const ValueKey('architect-level-symbol-quadrantTarget'),
        );
        expect(targetSymBtn, findsOneWidget);
        await tester.tap(targetSymBtn);
        await tester.pumpAndSettle();

        final mouse = await tester.createGesture(
          kind: ui.PointerDeviceKind.mouse,
        );
        await mouse.addPointer(
          location: workspace.screen(tester, const Offset(2, 2)),
        );
        await mouse.moveTo(workspace.screen(tester, const Offset(3, 3)));
        await tester.pump();
        expect(
          workspace.overlay(tester).levelPreview?.elevation,
          model.project.activeStorey.elevation - .25,
        );
        await mouse.removePointer();

        // Place level marker inside the slab
        await workspace.wallTap(tester, const Offset(3.0, 3.0));
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.elevationMarkers, hasLength(1));
        final placed = model.project.activeStorey.elevationMarkers.single;
        expect(placed.symbol, ArchitectLevelSymbol.quadrantTarget);
        expect(placed.elevation, model.project.activeStorey.elevation - .25);

        // Switch to Select mode and tap on the text label area of the placed marker
        await editing.ensureSelectionTool(tester);
        final scale = workspace.camera(tester).scale;
        final levelCanvas = ArchitectVectorCanvas();
        ArchitectElementsPainterHelper.drawElevationMarkers(
          canvas: levelCanvas,
          storey: model.project.activeStorey,
          project: model.project,
          zoomScale: scale,
        );
        final textTapPoint = levelCanvas.operations
            .whereType<ArchitectVectorText>().first.bounds.center;
        await workspace.wallTap(tester, textTapPoint);
        await tester.pumpAndSettle();
        final chooser = find.byType(ArchitectCandidatePicker);
        if (chooser.evaluate().isNotEmpty) {
          final picker = tester.widget<ArchitectCandidatePicker>(chooser);
          final index = picker.labels.indexWhere((label) => label.id == placed.id);
          expect(index, isNonNegative);
          picker.onIndex(index);
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('architect-candidate-list')));
          await tester.pumpAndSettle();
        }

        expect(
          workspace.overlay(tester).selectedElementId,
          placed.id,
          reason: 'textTapPoint=$textTapPoint',
        );
        expect(
          find.byKey(const ValueKey('architect-selection-properties')),
          findsOneWidget,
        );

        // Edit via Properties dialog (workspace.open defaults to English UI)
        await tester.tap(
          find.byKey(const ValueKey('architect-selection-properties')),
        );
        await tester.pumpAndSettle();
        final levelField = tester.widget<ArchitectPropertyNumberField>(
          find.byKey(const ValueKey('architect-property-elevation')),
        );
        expect(levelField.value, -.25);
        expect(levelField.readOnly, isTrue);
        await tester.tap(find.text('Target quadrants').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Filled triangle').last);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('architect-properties-save')),
        );
        await tester.pumpAndSettle();

        expect(
          model.project.activeStorey.elevationMarkers.single.symbol,
          ArchitectLevelSymbol.elevationFilled,
        );

        // Direct drag moves the selected level marker cleanly
        final drag = await tester.startGesture(
          workspace.screen(tester, const Offset(3.0, 3.0)),
          pointer: 98,
        );
        await drag.moveTo(workspace.screen(tester, const Offset(4.5, 4.0)));
        await tester.pump();
        await drag.up();
        await tester.pumpAndSettle();

        final moved = model.project.activeStorey.elevationMarkers.single;
        expect(moved.position.dx, closeTo(4.5, 0.25));
        expect(moved.position.dy, closeTo(4.0, 0.25));

        // Delete removes the marker and Undo restores it
        await tester.tap(
          find.byKey(const ValueKey('architect-selection-delete')),
        );
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.elevationMarkers, isEmpty);

        model.undo();
        await tester.pumpAndSettle();
        expect(model.project.activeStorey.elevationMarkers, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
