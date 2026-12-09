import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_editor.dart';
import 'package:kotoview/src/features/architect/widgets/architect_projection_status.dart';

/// Widget tests use a fake clock, while compute() workers use real isolate
/// messages. Let those messages arrive before settling UI animations.
Future<void> settleProjection(WidgetTester tester, {int attempts = 250}) async {
  await tester.pump(const Duration(milliseconds: 1));
  for (var i = 0; i < attempts; i++) {
    final busy = tester
        .widgetList<ArchitectProjectionStatus>(
          find.byType(ArchitectProjectionStatus),
        )
        .any((status) => !status.failed) ||
        tester.widgetList<ArchitectProjectionEditor>(
          find.byType(ArchitectProjectionEditor),
        ).any((editor) => editor.geometryLoading);
    if (!busy && !tester.binding.hasScheduledFrame) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  throw TestFailure('Architectural projection worker did not complete');
}
