import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_editor.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_status.dart';

/// Finds the interactive measurement on the drawing through its semantics.
Rect projectionMeasureBadge(WidgetTester tester, String label) {
  final canvases = find.descendant(
    of: find.byType(ArchitectProjectionEditor),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter?.semanticsBuilder != null,
    ),
  );
  final badges = [
    for (final (i, paint) in tester.widgetList<CustomPaint>(canvases).indexed)
      for (final badge in paint.painter!.semanticsBuilder!(
        tester.getSize(canvases.at(i)),
      ))
        (
          badge.properties.label,
          badge.rect.shift(tester.getTopLeft(canvases.at(i))),
        ),
  ];
  final matches = badges.where(
    (badge) => badge.$1?.startsWith('$label ') == true,
  );
  expect(matches, hasLength(1), reason: 'Expected $label in $badges');
  return matches.single.$2;
}

/// Widget tests use a fake clock, while compute() workers use real isolate
/// messages. Let those messages arrive before settling UI animations.
Future<void> settleProjection(WidgetTester tester, {int attempts = 250}) async {
  await tester.pump(const Duration(milliseconds: 1));
  for (var i = 0; i < attempts; i++) {
    final busy =
        tester
            .widgetList<ArchitectProjectionStatus>(
              find.byType(ArchitectProjectionStatus),
            )
            .any((status) => !status.failed) ||
        tester
            .widgetList<ArchitectProjectionEditor>(
              find.byType(ArchitectProjectionEditor),
            )
            .any((editor) => editor.geometryLoading);
    if (!busy && !tester.binding.hasScheduledFrame) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  throw TestFailure('Architectural projection worker did not complete');
}
