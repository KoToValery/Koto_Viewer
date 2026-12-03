import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/rendering/architect_3d_annotations.dart';
import 'package:kotoview/src/features/architect/rendering/architect_landscape_painter_helper.dart';
import 'package:kotoview/src/features/architect/screens/architect_workspace_screen.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_candidate_picker.dart';
import 'package:kotoview/src/features/architect/widgets/architect_landscape_bar.dart';
import 'package:kotoview/src/features/architect/widgets/architect_pathway_properties_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_radial_menu.dart';
import 'package:kotoview/src/features/architect/widgets/architect_viewport.dart';
import 'package:kotoview/src/features/bim_projects/models/bim_work_project.dart';
import 'package:kotoview/src/features/cad_3d/rendering/cad_3d_picking.dart';
import 'package:kotoview/src/features/cad_3d/widgets/cad_3d_viewport.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'architect_elevation_ui_test.dart' as qa;
import 'architect_workspace_interaction_test.dart' as workspace;

ArchitectCommandController _controller() => ArchitectCommandController(
  ArchitectProject(
    id: 'p-landscape',
    name: 'Landscape UI Test',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    activeStoreyId: 's1',
    storeys: const [ArchitectStorey(id: 's1', name: 'Floor 1')],
  ),
);

BimWorkProject _bimProject() => BimWorkProject(
  id: 'bim-landscape',
  name: 'Landscape UI Test',
  projectType: BimProjectType.architectural,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Future<void> _pumpWorkspace(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ArchitectWorkspaceScreen(
        commandController: _controller(),
        bimProject: _bimProject(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openLandscapeCategory(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('architect-tool-category')));
  await tester.pumpAndSettle();
  final landscapeCat = find.byKey(
    const ValueKey('architect-category-landscape'),
  );
  expect(landscapeCat, findsOneWidget);
  await tester.ensureVisible(landscapeCat);
  await tester.tap(landscapeCat);
  await tester.pumpAndSettle();
  await _selectLandscapeTool(tester, ArchitectTool.terrain);
  await tester.pumpAndSettle();
  expect(find.byType(ArchitectLandscapeBar), findsOneWidget);
}

Future<void> _selectLandscapeTool(
  WidgetTester tester,
  ArchitectTool tool,
) async {
  final btn = find.byKey(ValueKey('architect-tool-${tool.name}'));
  expect(btn, findsOneWidget);
  await tester.ensureVisible(btn);
  await tester.tap(btn);
  await tester.pump();
}

Finder _chipFinder(String label) => find.ancestor(
  of: find.descendant(
    of: find.byType(ArchitectLandscapeBar),
    matching: find.text(label),
  ),
  matching: find.byType(ChoiceChip),
);

Future<void> _tapChip(WidgetTester tester, String label) async {
  final chip = _chipFinder(label);
  expect(chip, findsOneWidget, reason: 'Expected ChoiceChip "$label"');
  await tester.ensureVisible(chip);
  await tester.tap(chip);
  await tester.pump();
}

void _expectChipSelected(
  WidgetTester tester,
  String label, {
  required bool selected,
}) {
  final chipFinder = _chipFinder(label);
  expect(chipFinder, findsOneWidget, reason: 'Expected ChoiceChip "$label"');
  final chip = tester.widget<ChoiceChip>(chipFinder);
  expect(
    chip.selected,
    selected,
    reason: 'Expected ChoiceChip "$label" selected=$selected',
  );
}

Future<void> _selectPopupOption(
  WidgetTester tester,
  String popupKey,
  String itemText,
) async {
  final popup = find.byKey(ValueKey(popupKey));
  expect(popup, findsOneWidget);
  await tester.ensureVisible(popup);
  await tester.tap(popup);
  await tester.pumpAndSettle();
  final item = find.text(itemText).last;
  await tester.tap(item);
  await tester.pumpAndSettle();
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(ArchitectLandscapeBar)))!;

void main() {
  setUpAll(qa.loadQaFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final locale in const [Locale('en'), Locale('bg')]) {
    testWidgets(
      'Streamlined Landscape bar controls & Contour Auto-trace / Spline modes work cleanly (${locale.languageCode})',
      (tester) async {
        await _pumpWorkspace(tester, locale: locale);
        await _openLandscapeCategory(tester);
        final l10n = _l10n(tester);

        // Verify removed clutter is absent from ArchitectLandscapeBar
        expect(
          find.byKey(const ValueKey('architect-terrain-sync-geodesy')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-landscape-fillet')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-landscape-chamfer')),
          findsNothing,
        );

        // 1. Contour tool (Хоризонтал): Auto-trace vs Manual Spline toggle,
        // and terrain-only controls (Existing/Proposed, ±0.00 datum, Create Proposed) are excluded.
        await _selectLandscapeTool(tester, ArchitectTool.contour);
        expect(
          find.byKey(const ValueKey('architect-terrain-datum')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-terrain-create-proposed')),
          findsNothing,
        );
        expect(
          _chipFinder(ArchitectTerrainState.existing.label(l10n)),
          findsNothing,
        );
        expect(
          _chipFinder(ArchitectTerrainState.proposed.label(l10n)),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-contour-elevation')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('architect-terrain-contour-interval')),
          findsOneWidget,
        );
        expect(
          find.text('${l10n.architectTerrainContourIntervalShort}: 0.00 m'),
          findsOneWidget,
        );
        // Set Δh = 0.50 m directly via keypad dialog and verify step nudge buttons appear in elevation dialog
        final intervalChip = find.byKey(
          const ValueKey('architect-terrain-contour-interval'),
        );
        await tester.ensureVisible(intervalChip);
        await tester.tap(intervalChip);
        await tester.pumpAndSettle();
        for (final key in ['0', '.', '5']) {
          await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
          await tester.pump();
        }
        await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
        await tester.pumpAndSettle();
        expect(
          find.text('${l10n.architectTerrainContourIntervalShort}: 0.50 m'),
          findsOneWidget,
        );
        final contourElevChip = find.byKey(
          const ValueKey('architect-contour-elevation'),
        );
        await tester.ensureVisible(contourElevChip);
        await tester.tap(contourElevChip);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('bim-numeric-step-minus')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('bim-numeric-step-plus')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('bim-numeric-step-plus')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('architect-contour-major')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('architect-contour-closed')),
          findsOneWidget,
        );
        final autoChip = tester.widget<ChoiceChip>(
          find.byKey(const ValueKey('architect-contour-auto-trace')),
        );
        final manualChip = tester.widget<ChoiceChip>(
          find.byKey(const ValueKey('architect-contour-manual-spline')),
        );
        expect(autoChip.selected, isTrue);
        expect(manualChip.selected, isFalse);

        final manualFinder = find.byKey(
          const ValueKey('architect-contour-manual-spline'),
        );
        await tester.ensureVisible(manualFinder);
        await tester.tap(manualFinder);
        await tester.pump();
        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const ValueKey('architect-contour-auto-trace')),
              )
              .selected,
          isFalse,
        );
        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const ValueKey('architect-contour-manual-spline')),
              )
              .selected,
          isTrue,
        );

        // 2. Vegetation: compact species popup + placement mode chips
        await _selectLandscapeTool(tester, ArchitectTool.vegetation);
        _expectChipSelected(
          tester,
          ArchitectVegetationPlacementMode.single.label(l10n),
          selected: true,
        );
        await _selectPopupOption(
          tester,
          'architect-vegetation-species',
          ArchitectPlantSpecies.trimmedHedge.label(l10n),
        );
        expect(
          _chipFinder(ArchitectVegetationPlacementMode.single.label(l10n)),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-vegetation-hedge-width')),
          findsOneWidget,
        );

        await _selectPopupOption(
          tester,
          'architect-vegetation-species',
          ArchitectPlantSpecies.coniferPine.label(l10n),
        );
        await _tapChip(
          tester,
          ArchitectVegetationPlacementMode.row.label(l10n),
        );
        _expectChipSelected(
          tester,
          ArchitectVegetationPlacementMode.row.label(l10n),
          selected: true,
        );
        expect(
          find.byKey(const ValueKey('architect-vegetation-spacing')),
          findsOneWidget,
        );

        // 3. Site Fence: compact preset popup + height/thickness chips
        await _selectLandscapeTool(tester, ArchitectTool.siteFence);
        await _selectPopupOption(
          tester,
          'architect-fence-preset',
          ArchitectSiteFencePreset.rcRetaining.label(l10n),
        );
        expect(
          find.descendant(
            of: find.byType(ArchitectLandscapeBar),
            matching: find.text('${l10n.architectFenceHeight} 1.60 m'),
          ),
          findsOneWidget,
        );

        // 4. Pathway: compact material & curb popups + closed pad toggle
        await _selectLandscapeTool(tester, ArchitectTool.pathway);
        await _selectPopupOption(
          tester,
          'architect-pathway-curb',
          ArchitectPathwayCurbMode.none.label(l10n),
        );
        expect(
          find.byKey(const ValueKey('architect-pathway-curb-width')),
          findsNothing,
        );
        await _selectPopupOption(
          tester,
          'architect-pathway-material',
          ArchitectPavingMaterial.timberDecking.label(l10n),
        );
        await _tapChip(tester, l10n.architectPathwayClosedPad);
        _expectChipSelected(
          tester,
          l10n.architectPathwayClosedPad,
          selected: true,
        );

        // 5. Street: marking popup + sidewalk & closed toggles
        await _selectLandscapeTool(tester, ArchitectTool.street);
        await _selectPopupOption(
          tester,
          'architect-street-marking',
          ArchitectRoadMarkingStyle.solid.label(l10n),
        );
        await _tapChip(tester, l10n.architectStreetSidewalkLeft);
        _expectChipSelected(
          tester,
          l10n.architectStreetSidewalkLeft,
          selected: false,
        );

        // 6. Terrain: only draw-related commands (Existing/Proposed + Boundary/Rectangular) when drafting new terrain
        await _selectLandscapeTool(tester, ArchitectTool.terrain);
        _expectChipSelected(
          tester,
          ArchitectTerrainState.existing.label(l10n),
          selected: true,
        );
        await _tapChip(tester, ArchitectTerrainState.proposed.label(l10n));
        _expectChipSelected(
          tester,
          ArchitectTerrainState.proposed.label(l10n),
          selected: true,
        );
        await _tapChip(
          tester,
          ArchitectTerrainDraftMode.boundaryRect.label(l10n),
        );
        _expectChipSelected(
          tester,
          ArchitectTerrainDraftMode.boundaryRect.label(l10n),
          selected: true,
        );
        expect(
          _chipFinder(ArchitectTerrainDraftMode.boundary.label(l10n)),
          findsOneWidget,
        );
        // Secondary object commands are hidden until an existing terrain object is selected
        for (final hiddenMode in const [
          ArchitectTerrainDraftMode.pad,
          ArchitectTerrainDraftMode.hole,
          ArchitectTerrainDraftMode.spot,
          ArchitectTerrainDraftMode.contour,
          ArchitectTerrainDraftMode.pickContour,
        ]) {
          expect(_chipFinder(hiddenMode.label(l10n)), findsNothing);
        }
        expect(
          find.byKey(const ValueKey('architect-terrain-datum')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('architect-terrain-create-proposed')),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Imperial project uses ft for contour interval Δh and converts to meters cleanly', (tester) async {
    final ctrl = ArchitectCommandController(
      ArchitectProject(
        id: 'p-imp',
        name: 'Imperial Terrain Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        units: BimDistanceUnit.inches,
        levelUnits: BimDistanceUnit.feet,
        activeStoreyId: 's1',
        storeys: const [ArchitectStorey(id: 's1', name: 'Floor 1')],
      ),
    );
    addTearDown(ctrl.dispose);

    tester.view.physicalSize = const Size(500, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ArchitectWorkspaceScreen(
          commandController: ctrl,
          bimProject: _bimProject(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openLandscapeCategory(tester);
    await _selectLandscapeTool(tester, ArchitectTool.contour);
    final l10n = _l10n(tester);

    expect(
      find.text('${l10n.architectTerrainContourIntervalShort}: 0.00 ft'),
      findsOneWidget,
    );
    final chip = find.byKey(const ValueKey('architect-terrain-contour-interval'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bim-number-key-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
    await tester.pumpAndSettle();

    expect(
      find.text('${l10n.architectTerrainContourIntervalShort}: 1.00 ft'),
      findsOneWidget,
    );
    // Stored internally in meters: 1 ft = 0.3048 m
    expect(ctrl.project.existingTerrain.contourInterval, closeTo(0.3048, 1e-4));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Pathway tool displays Wall-style top drafting bar, corner chamfer/fillet toggles, and selection actions bar',
    (tester) async {
      await _pumpWorkspace(tester, locale: const Locale('en'));
      await _openLandscapeCategory(tester);
      await _selectLandscapeTool(tester, ArchitectTool.pathway);
      await tester.pumpAndSettle();

      // Bottom sub-bar has drawing mode popup
      expect(
        find.byKey(const ValueKey('architect-pathway-drawing-mode')),
        findsOneWidget,
      );

      // Top drafting bar mirrors Wall drafting menu + chamfer/fillet toggles
      expect(
        find.byKey(const ValueKey('pathway-draft-reference-dropdown')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('pathway-draft-flip')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('pathway-draft-length')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('pathway-draft-arc')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('pathway-draft-chamfer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('pathway-draft-fillet')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('pathway-draft-chain')), findsOneWidget);

      // Tapping draft chamfer shows corner distance badge
      final chamferBtn = find.byKey(const ValueKey('pathway-draft-chamfer'));
      await tester.ensureVisible(chamferBtn);
      await tester.tap(chamferBtn);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('pathway-draft-corner-dim')),
        findsOneWidget,
      );

      // Tapping fillet replaces chamfer with radius badge
      final filletBtn = find.byKey(const ValueKey('pathway-draft-fillet'));
      await tester.ensureVisible(filletBtn);
      await tester.tap(filletBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('R='), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ArchitectPathwayPropertiesDialog exposes editable slope field and reset to terrain',
    (tester) async {
      const pw = ArchitectPathway(
        id: 'pw_props_1',
        points: [Offset(0, 0), Offset(10, 0)],
        width: 1.50,
      );
      final project = ArchitectProject(
        id: 'p_pw_props',
        name: 'Pathway Props Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        storeys: const [
          ArchitectStorey(id: 's0', name: 'Ground', pathways: [pw]),
        ],
        activeStoreyId: 's0',
      );
      List<ArchitectPathway>? saved;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('bg'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArchitectPathwayPropertiesDialog(
              project: project,
              pathways: const [pw],
              terrainSlopePercent: 6.40,
              onApply: (updated) {
                saved = updated;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final slopeField = find.byKey(
        const ValueKey('architect-pathway-prop-slope'),
      );
      expect(slopeField, findsOneWidget);
      expect(find.textContaining('6.40'), findsWidgets);

      // Edit slope manually to 3.5%
      await tester.enterText(slopeField, '3.5');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-pathway-prop-slope-reset')),
        findsOneWidget,
      );

      // Reset back to terrain clears slopePercent to null
      await tester.tap(
        find.byKey(const ValueKey('architect-pathway-prop-slope-reset')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('architect-pathway-prop-slope-reset')),
        findsNothing,
      );

      // Enter 2.25% again and Apply
      await tester.enterText(slopeField, '2.25');
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('architect-pathway-prop-apply')),
      );
      await tester.pumpAndSettle();
      expect(saved, isNotNull);
      expect(saved!.single.slopePercent, closeTo(2.25, 1e-4));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Manual SpotZ points on terrain can be selected, moved, edited in Z, and deleted',
    (tester) async {
      var initial = ArchitectProject.starterWithCatalog(
        name: 'SpotZ Lifecycle Test',
        storeyCount: 1,
      );
      final siteId = initial.siteStorey!.id;
      initial = initial
          .copyWith(activeStoreyId: siteId)
          .copyWith(
            existingTerrain: const ArchitectTerrainSurface(
              state: ArchitectTerrainState.existing,
              datumElevation: 100.0,
              boundaries: [
                ArchitectTerrainBoundary(
                  id: 'bnd_1',
                  polygon: [
                    Offset(0, 0),
                    Offset(20, 0),
                    Offset(20, 20),
                    Offset(0, 20),
                  ],
                ),
              ],
              spots: [
                ArchitectTerrainSpot(
                  id: 'terr_spot_1',
                  position: Offset(10, 10),
                  elevation: 2.5,
                  rawAbsoluteElevation: 102.5,
                  hostBoundaryId: 'bnd_1',
                ),
              ],
            ),
          );
      final ctrl = ArchitectCommandController(initial);
      addTearDown(ctrl.dispose);

      await workspace.open(tester, ctrl);

      // 1. Candidate label for SpotZ uses localized SpotZ name + elevation (not fallback Select).
      final ctx = tester.element(find.byType(ArchitectWorkspaceScreen));
      final labels = architectCandidateLabels(
        ctx,
        ctrl.project,
        const ['terr_spot_1', 'bnd_1'],
      );
      expect(labels.first.label, contains('Spot Z'));
      expect(labels.first.label, contains('102.50'));

      // 2. Tap SpotZ on touch inside enclosing boundary -> selects SpotZ (not boundary!).
      final spotScreen = workspace.screen(tester, const Offset(10, 10));
      await tester.tapAt(spotScreen, kind: PointerDeviceKind.touch);
      await tester.pumpAndSettle();

      // Verify selection actions & landscape bar Edit Z are visible.
      final editZBtn = find.byKey(
        const ValueKey('architect-selection-edit-elevation'),
      );
      expect(editZBtn, findsOneWidget);
      expect(
        find.byKey(const ValueKey('architect-terrain-edit-elevation')),
        findsOneWidget,
      );

      // 3. Edit elevation via selection action bar keypad dialog.
      await tester.tap(editZBtn);
      await tester.pumpAndSettle();
      for (final key in ['1', '0', '4', '.', '2', '5']) {
        await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
      await tester.pumpAndSettle();

      expect(ctrl.project.existingTerrain.spots.single.rawAbsoluteElevation, closeTo(104.25, 1e-4));
      expect(ctrl.project.existingTerrain.spots.single.elevation, closeTo(4.25, 1e-4));

      // 4. Move the selected SpotZ by dragging its offset touch-grip handle.
      final cam = workspace.camera(tester);
      final painter = workspace.overlay(tester);
      final handleModel = ArchitectLandscapePainterHelper.spotOffsetHandle(
        const Offset(10, 10),
        painter.handleOffsetLength / cam.scale,
      );
      final handleScreen = workspace.screen(tester, handleModel);
      final targetScreen = workspace.screen(tester, handleModel + const Offset(3, 2));
      final gesture = await tester.startGesture(
        handleScreen,
        kind: PointerDeviceKind.touch,
      );
      await tester.pump();
      await gesture.moveTo(targetScreen);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      final movedPos = ctrl.project.existingTerrain.spots.single.position;
      expect((movedPos - const Offset(13, 12)).distance, lessThan(0.5));

      // 4b. Tapping an existing SpotZ while in Terrain -> Spot Z mode selects it instead of adding a duplicate.
      await _tapChip(tester, ArchitectTerrainDraftMode.spot.label(_l10n(tester)));
      await tester.pumpAndSettle();
      await tester.tapAt(
        workspace.screen(tester, movedPos),
        kind: PointerDeviceKind.touch,
      );
      await tester.pumpAndSettle();
      expect(ctrl.project.existingTerrain.spots, hasLength(1));
      expect(
        find.byKey(const ValueKey('architect-selection-edit-elevation')),
        findsOneWidget,
      );

      // 5. Delete the selected SpotZ via selection delete action.
      final deleteBtn = find.byKey(
        const ValueKey('architect-selection-delete'),
      );
      expect(deleteBtn, findsOneWidget);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      expect(ctrl.project.existingTerrain.spots, isEmpty);

      // Undo restores the SpotZ.
      ctrl.undo();
      await tester.pumpAndSettle();
      expect(ctrl.project.existingTerrain.spots, hasLength(1));

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Windows mouse hover shows visible snap and cursor changes for SpotZ, level and dimension',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var initial = ArchitectProject.starterWithCatalog(
        name: 'Desktop Snap Test',
        storeyCount: 1,
      );
      final siteId = initial.siteStorey!.id;
      initial = initial
          .updateActiveStorey(
            initial.activeStorey.copyWith(
              walls: const [
                ArchitectWall(
                  id: 'w1',
                  startPoint: Offset(0, 0),
                  endPoint: Offset(10, 0),
                ),
              ],
            ),
          )
          .copyWith(activeStoreyId: siteId)
          .copyWith(
            existingTerrain: const ArchitectTerrainSurface(
              state: ArchitectTerrainState.existing,
              datumElevation: 100.0,
              boundaries: [
                ArchitectTerrainBoundary(
                  id: 'bnd_1',
                  polygon: [
                    Offset(0, 0),
                    Offset(12, 0),
                    Offset(12, 12),
                    Offset(0, 12),
                  ],
                ),
              ],
              spots: [
                ArchitectTerrainSpot(
                  id: 'terr_spot_hover',
                  position: Offset(5, 5),
                  elevation: 1.5,
                  rawAbsoluteElevation: 101.5,
                  hostBoundaryId: 'bnd_1',
                  manual: true,
                ),
              ],
            ),
          );
      final ctrl = ArchitectCommandController(initial);
      addTearDown(ctrl.dispose);

      await workspace.open(tester, ctrl);

      final snapOverlay = find.byKey(
        const ValueKey('architect-desktop-snap-pointer'),
      );
      MouseCursor viewportCursor() =>
          tester.widget<ArchitectViewport>(find.byType(ArchitectViewport)).cursor;

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(
        location: workspace.screen(tester, const Offset(3, 3)),
      );
      await tester.pump();

      Future<void> selectCategoryTool(String category, ArchitectTool tool) async {
        await tester.tap(find.byKey(const ValueKey('architect-tool-category')));
        await tester.pumpAndSettle();
        final cat = find.byKey(ValueKey('architect-category-$category'));
        await tester.ensureVisible(cat);
        await tester.tap(cat);
        await tester.pumpAndSettle();
        final toolBtn = find.byKey(ValueKey('architect-tool-${tool.name}'));
        await tester.ensureVisible(toolBtn);
        await tester.tap(toolBtn);
        await tester.pumpAndSettle();
      }

      // 1. Dimension tool: unsnapped -> precise, near boundary corner (0,0) -> cell + snap overlay.
      await selectCategoryTool('annotations', ArchitectTool.dimension);
      await mouse.moveTo(workspace.screen(tester, const Offset(3, 3)));
      await tester.pump();
      expect(snapOverlay, findsOneWidget);
      expect(viewportCursor(), SystemMouseCursors.precise);

      await mouse.moveTo(workspace.screen(tester, const Offset(0.05, 0.05)));
      await tester.pump();
      expect(snapOverlay, findsOneWidget);
      expect(viewportCursor(), SystemMouseCursors.cell);
      expect(workspace.overlay(tester).activeSnapLabel, isNotNull);

      // 2. Level (elevation mark) tool: near corner (12,0) -> cell + visible snap.
      await selectCategoryTool('annotations', ArchitectTool.level);
      await mouse.moveTo(workspace.screen(tester, const Offset(11.95, 0.05)));
      await tester.pump();
      expect(snapOverlay, findsOneWidget);
      expect(viewportCursor(), SystemMouseCursors.cell);
      expect(workspace.overlay(tester).activeSnapLabel, isNotNull);

      // 3. Switch back to Select: hovering SpotZ gives click cursor; selecting it reveals Spot Z chip.
      await selectCategoryTool('selection', ArchitectTool.select);
      await mouse.moveTo(workspace.screen(tester, const Offset(5, 5)));
      await tester.pump();
      expect(viewportCursor(), SystemMouseCursors.click);
      await tester.tapAt(
        workspace.screen(tester, const Offset(5, 5)),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();

      await _tapChip(tester, ArchitectTerrainDraftMode.spot.label(_l10n(tester)));
      await tester.pumpAndSettle();

      await mouse.moveTo(workspace.screen(tester, const Offset(11.95, 0.05)));
      await tester.pump();
      expect(snapOverlay, findsOneWidget);
      expect(viewportCursor(), SystemMouseCursors.cell);

      await mouse.moveTo(workspace.screen(tester, const Offset(5, 5)));
      await tester.pump();
      expect(viewportCursor(), SystemMouseCursors.click);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Workspace 3D SpotZ command edits elevation and deletes SpotZ with undo',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var initial = ArchitectProject.starterWithCatalog(
        name: 'Workspace 3D SpotZ',
        storeyCount: 1,
      );
      initial = initial.copyWith(
        activeStoreyId: initial.siteStorey!.id,
        existingTerrain: const ArchitectTerrainSurface(
          state: ArchitectTerrainState.existing,
          datumElevation: 100.0,
          boundaries: [
            ArchitectTerrainBoundary(
              id: 'bnd_1',
              polygon: [
                Offset(0, 0),
                Offset(20, 0),
                Offset(20, 20),
                Offset(0, 20),
              ],
            ),
          ],
          spots: [
            ArchitectTerrainSpot(
              id: 'terr_spot_3d',
              position: Offset(10, 10),
              elevation: 2.5,
              rawAbsoluteElevation: 102.5,
              hostBoundaryId: 'bnd_1',
              manual: true,
            ),
          ],
        ),
      );
      final ctrl = ArchitectCommandController(initial);
      addTearDown(ctrl.dispose);

      await workspace.open(tester, ctrl);
      await tester.tap(find.byKey(const ValueKey('architect-view-3d')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('architect-3d-spot-z')));
      await tester.pumpAndSettle();

      final input = find.byKey(const ValueKey('cad-3d-input'));
      final view = tester.widget<Cad3DViewport>(find.byType(Cad3DViewport));
      final size = tester.getSize(input);
      final projection = Cad3DProjection(
        camera: view.controller.camera,
        bounds: view.mesh.bounds,
        viewport: size,
      );
      final markers = Architect3dAnnotationPainter.layoutSpotMarkers(
        projection: projection,
        project: ctrl.project,
        size: size,
        compactTouch: true,
        stateFilter: null,
      );
      expect(markers.map((m) => m.spot.id), ['terr_spot_3d']);
      final handleScreen = tester.getTopLeft(input) + markers.single.handle;

      await tester.tapAt(handleScreen, kind: PointerDeviceKind.touch);
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(find.byType(ArchitectRadialMenu), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('architect-radial-edit')));
      await tester.pumpAndSettle();
      for (final key in ['1', '0', '6', '.', '7', '5']) {
        await tester.tap(find.byKey(ValueKey('bim-number-key-$key')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('bim-numeric-dialog-apply')));
      await tester.pumpAndSettle();

      expect(
        ctrl.project.existingTerrain.spots.single.rawAbsoluteElevation,
        closeTo(106.75, 1e-4),
      );

      // Re-select updated 3D handle position and delete from 3D, then undo restores.
      final updatedView = tester.widget<Cad3DViewport>(
        find.byType(Cad3DViewport),
      );
      final updatedMarkers = Architect3dAnnotationPainter.layoutSpotMarkers(
        projection: Cad3DProjection(
          camera: updatedView.controller.camera,
          bounds: updatedView.mesh.bounds,
          viewport: tester.getSize(input),
        ),
        project: ctrl.project,
        size: tester.getSize(input),
        compactTouch: true,
        stateFilter: null,
      );
      final updatedHandleScreen =
          tester.getTopLeft(input) + updatedMarkers.single.handle;
      await tester.tapAt(updatedHandleScreen, kind: PointerDeviceKind.touch);
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('architect-radial-delete')));
      await tester.pumpAndSettle();
      expect(ctrl.project.existingTerrain.spots, isEmpty);

      ctrl.undo();
      await tester.pumpAndSettle();
      expect(ctrl.project.existingTerrain.spots, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );
}
