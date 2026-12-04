import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/rendering/architect_2d_painter.dart';
import 'package:kotoview/src/features/architect/widgets/architect_tool_palette.dart';
import 'package:kotoview/src/features/architect/widgets/architect_selection_control.dart';
import 'package:kotoview/src/features/architect/services/architect_marquee_tool.dart';

final toolsByIcon = {
  Icons.pan_tool_rounded: ArchitectTool.pan,
  Icons.near_me_outlined: ArchitectTool.select,
  Icons.line_weight_rounded: ArchitectTool.wall,
  Icons.meeting_room_rounded: ArchitectTool.door,
  Icons.window_rounded: ArchitectTool.window,
  Icons.view_column_rounded: ArchitectTool.column,
  Icons.horizontal_rule_rounded: ArchitectTool.beam,
  Icons.layers_rounded: ArchitectTool.slab,
  Icons.crop_free_rounded: ArchitectTool.opening,
  Icons.stairs_rounded: ArchitectTool.stair,
  Icons.space_dashboard_rounded: ArchitectTool.zone,
  Icons.home_rounded: ArchitectTool.apartment,
  Icons.straighten_rounded: ArchitectTool.dimension,
  Icons.change_history_rounded: ArchitectTool.level,
  Icons.title_rounded: ArchitectTool.text,
  Icons.timeline_rounded: ArchitectTool.cadLine,
  Icons.crop_square_rounded: ArchitectTool.cadRect,
  Icons.radio_button_unchecked_rounded: ArchitectTool.cadCircle,
  Icons.texture_rounded: ArchitectTool.hatch,
  Icons.grid_on_rounded: ArchitectTool.axis,
  Icons.square_foot_rounded: ArchitectTool.measure,
  Icons.splitscreen_outlined: ArchitectTool.section,
  Icons.apartment: ArchitectTool.elevation,
};

Future<void> prepare(WidgetTester tester, IconData icon) async {
  final tool = toolsByIcon[icon]!;
  final control = find.byKey(ValueKey('architect-tool-${tool.name}'));
  if (control.evaluate().isEmpty) {
    await chooseCategory(tester, ArchitectToolCategory.of(tool));
  }
  await tester.ensureVisible(control);
}

Future<void> chooseCategory(
  WidgetTester tester,
  ArchitectToolCategory category,
) async {
  final button = find.byKey(ValueKey('architect-category-rail-${category.name}'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, IconData icon) async {
  await prepare(tester, icon);
  await tester.tap(find.byKey(ValueKey('architect-tool-${toolsByIcon[icon]!.name}')),
  );
}

Future<void> selectionAction(WidgetTester tester, String key) async {
  final action = find.byKey(ValueKey(key));
  if (action.evaluate().isEmpty) {
    await tester.tap(find.byKey(const ValueKey('architect-selection-more')));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(action);
  await tester.tap(action);
  await tester.pumpAndSettle();
}

Future<void> chooseMulti(
  WidgetTester tester, {
  ArchitectSelectionOperation? operation,
}) async {
  await prepare(tester, Icons.near_me_outlined);
  final palette = tester.widget<ArchitectToolPalette>(
    find.byType(ArchitectToolPalette),
  );
  if (!palette.multiSelect) {
    final button = find.byKey(const ValueKey('architect-multi-select'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }
  if (operation != null) {
    tester
        .widget<ArchitectSelectionControl>(
          find.byType(ArchitectSelectionControl),
        )
        .onOperation!(operation);
    await tester.pumpAndSettle();
  }
}

Future<void> setMagnetic(WidgetTester tester, bool enabled) async {
  await tester.tap(find.byKey(const ValueKey('architect-settings')));
  await tester.pumpAndSettle();
  final toggle = find.byKey(const ValueKey('architect-settings-snap'));
  await tester.ensureVisible(toggle);
  if (tester.widget<SwitchListTile>(toggle).value != enabled) {
    await tester.tap(toggle);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const ValueKey('architect-settings-save')));
  await tester.pumpAndSettle();
}
