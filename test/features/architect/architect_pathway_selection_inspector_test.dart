import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/services/architect_selection.dart';
import 'package:kotoview/src/features/architect/widgets/architect_desktop_inspector_panel.dart';
import 'package:kotoview/src/features/architect/widgets/architect_element_properties_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ArchitectProject fixture({
    PathwayReferenceLine pathwayRef = PathwayReferenceLine.left,
  }) {
    const pathway = ArchitectPathway(
      id: 'path-1',
      points: [Offset(0, 0), Offset(6, 0)],
      width: 1.5,
      thickness: 0.14,
      referenceLine: PathwayReferenceLine.left,
    );
    final configured = pathway.copyWith(referenceLine: pathwayRef);
    const wall = ArchitectWall(
      id: 'wall-1',
      startPoint: Offset(0, 3),
      endPoint: Offset(5, 3),
      thickness: 0.25,
      height: 2.8,
      baseOffset: 0.1,
    );
    return ArchitectProject(
      id: 'proj-pathway-inspector',
      name: 'Pathway Inspector Test',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
      activeStoreyId: 'storey-1',
      storeys: [
        ArchitectStorey(
          id: 'storey-1',
          name: 'Ground Floor',
          elevation: 0,
          height: 2.8,
          walls: [wall],
          pathways: [configured],
        ),
      ],
    );
  }

  test(
    'ArchitectSelection.fields handles pathway referenceLine without calling ArchitectWall.fromJson',
    () {
      for (final ref in [
        PathwayReferenceLine.left,
        PathwayReferenceLine.right,
      ]) {
        final project = fixture(pathwayRef: ref);
        final fields = ArchitectSelection.fields(project, 'path-1');
        expect(fields['width'], 1.5);
        expect(fields['thickness'], 0.14);
        expect(fields.containsKey('coreThickness'), isFalse);
        expect(fields.containsKey('baseOffset'), isFalse);
        expect(fields.containsKey('endHeight'), isFalse);
        expect(fields.containsKey('tiltAngle'), isFalse);
      }
    },
  );

  test('ArchitectSelection.fields keeps wall schema fields for walls', () {
    final project = fixture();
    final fields = ArchitectSelection.fields(project, 'wall-1');
    expect(fields['baseOffset'], 0.1);
    expect(fields['coreThickness'], greaterThan(0));
    expect(fields['endHeight'], 2.8);
    expect(fields['tiltAngle'], 0.0);
  });

  test(
    'SetArchitectElementProperties updates pathway width and rejects wall-only reference edits',
    () {
      final project = fixture(pathwayRef: PathwayReferenceLine.left);
      final updated = const SetArchitectElementProperties(
        storeyId: 'storey-1',
        elementIds: {'path-1'},
        values: {'width': 2.0},
      ).apply(project);
      final nextPath = updated.activeStorey.pathways.singleWhere(
        (p) => p.id == 'path-1',
      );
      expect(nextPath.width, 2.0);
      expect(nextPath.referenceLine, PathwayReferenceLine.left);

      expect(
        () => const SetArchitectElementProperties(
          storeyId: 'storey-1',
          elementIds: {'path-1'},
          textValues: {'referenceLine': 'center'},
        ).apply(project),
        throwsArgumentError,
      );
    },
  );

  testWidgets(
    'ArchitectDesktopInspectorPanel and ArchitectElementPropertiesDialog render pathway with left referenceLine',
    (tester) async {
      final project = fixture(pathwayRef: PathwayReferenceLine.left);
      void noop() {}

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Row(
              children: [
                ArchitectDesktopInspectorPanel(
                  project: project,
                  activeTool: ArchitectTool.select,
                  selectedIds: const {'path-1'},
                  onClose: noop,
                  onOpenProperties: noop,
                  onClearSelection: noop,
                  onDeleteSelection: noop,
                  onAddUnderlay: noop,
                  onOpenLayers: noop,
                  onOpenSettings: noop,
                  onToggle3D: noop,
                ),
                Expanded(
                  child: ArchitectElementPropertiesDialog(
                    project: project,
                    elementIds: const {'path-1'},
                    onApply: (values, texts) => true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('architect-desktop-inspector')),
        findsOneWidget,
      );
      expect(find.byType(ArchitectElementPropertiesDialog), findsOneWidget);
    },
  );
}
