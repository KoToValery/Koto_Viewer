import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_pathway_angle_edit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'architect_workspace_interaction_test.dart' as workspace;

const _base = ArchitectPathway(id: 'base', points: [Offset.zero, Offset(6, 0)]);
const _left = ArchitectPathway(
  id: 'left',
  points: [Offset(-.25, 4), Offset.zero],
);
const _right = ArchitectPathway(
  id: 'right',
  points: [Offset(6, 0), Offset(6.32, 4)],
);
const _tail = ArchitectPathway(
  id: 'tail',
  points: [Offset(-.25, 4), Offset(2.75, 4.1875)],
);

ArchitectPathwayJointAngle _angle(
  List<ArchitectPathway> paths,
  String selected,
  String neighbor,
) => ArchitectPathwayAngleEdit.joints(
  paths.singleWhere((path) => path.id == selected),
  paths,
).singleWhere((joint) => joint.neighbor.id == neighbor);

List<ArchitectPathway> _edit(
  List<ArchitectPathway> paths,
  String neighbor,
  double degrees,
) {
  final updates = ArchitectPathwayAngleEdit.updates(
    _angle(paths, 'base', neighbor),
    paths,
    degrees,
  )!;
  return [
    for (final path in paths)
      if (updates[path.id] case final update?)
        path.copyWith(points: [update.start, update.end])
      else
        path,
  ];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'two end angles can be squared without moving the base or first branch',
    () {
      const original = [_base, _left, _right, _tail];
      final first = _edit(original, 'left', 90);
      final second = _edit(first, 'right', 90);
      expect(_angle(second, 'base', 'left').degrees, closeTo(90, 1e-8));
      expect(_angle(second, 'base', 'right').degrees, closeTo(90, 1e-8));
      expect(_angle(second, 'left', 'tail').degrees, closeTo(90, 1e-8));
      expect(second.first, same(_base));
      expect(second[1], same(first[1]));
      expect(second[3], same(first[3]));
      expect(second[1].chordLength, closeTo(_left.chordLength, 1e-8));
      expect(second[3].startPoint, second[1].startPoint);
      expect(
        ArchitectPathwayAngleEdit.joints(_base, [
          _base,
          _left.copyWith(connectEnd: false),
          _right,
        ]).map((joint) => joint.neighbor.id),
        ['right'],
      );
    },
  );

  test('closed chain carries the edit around a protected right angle', () {
    const paths = [
      _base,
      ArchitectPathway(id: 'left', points: [Offset.zero, Offset(.3, 4)]),
      ArchitectPathway(id: 'top', points: [Offset(.3, 4), Offset(6, 3.5725)]),
      ArchitectPathway(id: 'right', points: [Offset(6, 3.5725), Offset(6, 0)]),
    ];
    expect(_angle(paths, 'left', 'top').degrees, closeTo(90, 1e-8));
    final updated = _edit(paths, 'left', 90);
    for (final (a, b) in [
      ('base', 'left'),
      ('base', 'right'),
      ('left', 'top'),
      ('top', 'right'),
    ]) {
      expect(_angle(updated, a, b).degrees, closeTo(90, 1e-8));
    }
    expect(updated[1].endPoint, updated[2].startPoint);
    expect(
      (updated[2].endPoint - updated[3].startPoint).distance,
      lessThan(1e-8),
    );
    expect(updated[3].endPoint, _base.endPoint);
    // All three other right angles constrain the now-rectangular loop.
    expect(
      ArchitectPathwayAngleEdit.updates(
        _angle(updated, 'base', 'left'),
        updated,
        85,
      ),
      isNull,
    );
  });

  testWidgets(
    'phone angle badges open the keypad and apply one undoable edit',
    (tester) async {
      final starter = ArchitectProject.starterWithCatalog(
        name: 'Path angles',
        storeyCount: 1,
      );
      final site = starter.siteStorey!.copyWith(
        pathways: const [_base, _left, _right, _tail],
      );
      final controller = ArchitectCommandController(
        starter.copyWith(
          storeys: [
            for (final storey in starter.storeys) storey.isSite ? site : storey,
          ],
          activeStoreyId: site.id,
        ),
      );
      addTearDown(controller.dispose);
      await workspace.open(tester, controller);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      workspace
          .camera(tester)
          .fit(const Rect.fromLTRB(-2, -2, 8, 6), padding: 48);
      await tester.pumpAndSettle();
      await tester.tapAt(workspace.screen(tester, const Offset(3, 0)));
      await tester.pumpAndSettle();

      Finder badge(bool atStart, String neighbor) =>
          find.byKey(ValueKey(('architect-pathway-angle', atStart, neighbor)));
      final left = badge(true, 'left'), right = badge(false, 'right');
      expect(left, findsOneWidget);
      expect(right, findsOneWidget);
      final before = controller.project.activeStorey.pathways;
      await tester.tap(left);
      await tester.pumpAndSettle();
      expect(find.text('Angle'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(controller.project.activeStorey.pathways, before);

      Future<void> square(Finder badge) async {
        await tester.tap(badge);
        await tester.pumpAndSettle();
        for (final digit in [9, 0]) {
          await tester.tap(find.byKey(ValueKey('bim-number-key-$digit')));
          await tester.pump();
        }
        await tester.tap(
          find.byKey(const ValueKey('bim-numeric-dialog-apply')),
        );
        await tester.pumpAndSettle();
      }

      final initialUndo = controller.undoCount;
      await square(left);
      final first = controller.project.activeStorey.pathways;
      expect(controller.undoCount, initialUndo + 1);
      expect(
        find.descendant(of: left, matching: find.text('90°')),
        findsOneWidget,
      );
      await square(right);
      final second = controller.project.activeStorey.pathways;
      expect(
        find.descendant(of: right, matching: find.text('90°')),
        findsOneWidget,
      );
      expect(_angle(second, 'base', 'left').degrees, closeTo(90, 1e-8));
      expect(controller.undoCount, initialUndo + 2);
      controller.undo();
      await tester.pumpAndSettle();
      expect(
        controller.project.activeStorey.pathways.map((path) => path.toJson()),
        first.map((path) => path.toJson()),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
