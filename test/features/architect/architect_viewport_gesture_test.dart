import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/features/architect/widgets/architect_viewport.dart';
import 'package:kotoview/src/features/bim_projects/controllers/bim_viewport_controller.dart';

void main() {
  testWidgets('Two-point placement navigates before either tap or held pick', (
    tester,
  ) async {
    final camera = BimViewportController();
    addTearDown(camera.dispose);
    var picks = 0;
    var engaged = false;
    var moves = 0;
    Offset? pickedPosition;
    await tester.pumpWidget(
      MaterialApp(
        home: ArchitectViewport(
          controller: camera,
          singlePointerPan: true,
          touchHoldToPlace: true,
          holdExistingHandles: true,
          isDraggingHandle: () => engaged,
          onToolDown: (_) {},
          onToolHoldStart: (_) => engaged = true,
          onToolMove: (_) => moves++,
          onToolHover: (_) {},
          onToolUp: (event) {
            picks++;
            pickedPosition = event.localPosition;
            engaged = false;
          },
          onToolCancel: () => engaged = false,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();

    for (var phase = 0; phase < 2; phase++) {
      final translation = camera.translation;
      final pan = await tester.startGesture(const Offset(100, 200));
      await pan.moveBy(const Offset(60, 40));
      await pan.up();
      expect(camera.translation, translation + const Offset(60, 40));
      expect(picks, phase);
      expect(engaged, isFalse);

      final first = await tester.startGesture(
        const Offset(100, 200),
        pointer: 21,
      );
      final second = await tester.startGesture(
        const Offset(300, 200),
        pointer: 22,
      );
      final scale = camera.scale;
      await second.moveTo(const Offset(360, 200));
      await second.up();
      await first.moveTo(const Offset(130, 200));
      await first.up();
      expect(camera.scale, greaterThan(scale));
      expect(picks, phase);
      expect(engaged, isFalse);

      if (phase == 0) {
        await tester.tapAt(const Offset(150, 250));
        expect(pickedPosition, const Offset(150, 250));
      } else {
        final hold = await tester.startGesture(const Offset(200, 300));
        await tester.pump(const Duration(milliseconds: 451));
        expect(engaged, isTrue);
        final heldTranslation = camera.translation;
        await hold.moveTo(const Offset(240, 340));
        await hold.up();
        expect(camera.translation, heldTranslation);
        expect(pickedPosition, const Offset(240, 340));
        expect(moves, 1);
      }
      expect(picks, phase + 1);
      expect(engaged, isFalse);
    }
  });

  testWidgets('Pending placement hold cannot activate after switching tools', (
    tester,
  ) async {
    final camera = BimViewportController();
    addTearDown(camera.dispose);
    var key = 1, holds = 0, releases = 0, contexts = 0;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return ArchitectViewport(
              controller: camera,
              interactionKey: key,
              singlePointerPan: true,
              touchHoldToPlace: true,
              isDraggingHandle: () => false,
              onToolHoldStart: (_) => holds++,
              onContextHold: (_) {
                contexts++;
                return true;
              },
              onToolDown: (_) {},
              onToolMove: (_) {},
              onToolHover: (_) {},
              onToolUp: (_) => releases++,
              onToolCancel: () {},
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
    await tester.pump();
    final old = await tester.startGesture(const Offset(100, 200));
    await tester.pump(const Duration(milliseconds: 100));
    rebuild(() => key++);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await old.up();
    expect(holds, 0);
    expect(releases, 0);
    expect(contexts, 0);
    final fresh = await tester.startGesture(const Offset(100, 200));
    await tester.pump(const Duration(milliseconds: 281));
    await fresh.up();
    expect(holds, 1);
    expect(releases, 1);
  });

  testWidgets(
    'A second finger cancels a pending hold before its timer activates',
    (tester) async {
      final camera = BimViewportController();
      addTearDown(camera.dispose);
      var holds = 0, releases = 0, contexts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ArchitectViewport(
            controller: camera,
            singlePointerPan: true,
            touchHoldToPlace: true,
            isDraggingHandle: () => false,
            onToolHoldStart: (_) => holds++,
            onContextHold: (_) {
              contexts++;
              return true;
            },
            onToolDown: (_) {},
            onToolMove: (_) {},
            onToolHover: (_) {},
            onToolUp: (_) => releases++,
            onToolCancel: () {},
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();
      final first = await tester.startGesture(
        const Offset(100, 200),
        pointer: 51,
      );
      await tester.pump(const Duration(milliseconds: 100));
      final second = await tester.startGesture(
        const Offset(300, 200),
        pointer: 52,
      );
      await tester.pump(const Duration(milliseconds: 750));
      await second.up();
      await first.up();
      expect(holds, 0);
      expect(releases, 0);
      expect(contexts, 0);
      await tester.tapAt(const Offset(100, 200));
      expect(releases, 1);
    },
  );
  testWidgets(
    'Single-pointer drafting never pans and commits its final position',
    (tester) async {
      final camera = BimViewportController();
      addTearDown(camera.dispose);
      var moves = 0;
      Offset? release;
      await tester.pumpWidget(
        MaterialApp(
          home: ArchitectViewport(
            controller: camera,
            singlePointerPan: false,
            isDraggingHandle: () => false,
            onToolDown: (_) {},
            onToolMove: (_) => moves++,
            onToolHover: (_) {},
            onToolUp: (e) => release = e.localPosition,
            onToolCancel: () {},
            child: const ColoredBox(color: Colors.white),
          ),
        ),
      );
      await tester.pump();
      final translation = camera.translation;
      final gesture = await tester.startGesture(const Offset(100, 200));
      await gesture.moveTo(const Offset(200, 250));
      await gesture.up();
      expect(moves, 1);
      expect(release, const Offset(200, 250));
      expect(camera.translation, translation);
    },
  );

  testWidgets('A pan that returns to its starting point cannot become a tap', (
    tester,
  ) async {
    final camera = BimViewportController();
    addTearDown(camera.dispose);
    var releases = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ArchitectViewport(
          controller: camera,
          singlePointerPan: true,
          isDraggingHandle: () => false,
          onToolDown: (_) {},
          onToolMove: (_) {},
          onToolHover: (_) {},
          onToolUp: (_) => releases++,
          onToolCancel: () {},
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    final gesture = await tester.startGesture(const Offset(100, 200));
    await gesture.moveTo(const Offset(200, 200));
    await gesture.moveTo(const Offset(100, 200));
    await gesture.up();
    expect(releases, 0);
  });

  testWidgets(
    'Pinch cancels a handle and suppresses every release until all fingers lift',
    (tester) async {
      final camera = BimViewportController();
      addTearDown(camera.dispose);
      var cancellations = 0;
      var releases = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ArchitectViewport(
            controller: camera,
            singlePointerPan: false,
            isDraggingHandle: () => true,
            onToolDown: (_) {},
            onToolMove: (_) {},
            onToolHover: (_) {},
            onToolUp: (_) => releases++,
            onToolCancel: () => cancellations++,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();
      final first = await tester.startGesture(
        const Offset(100, 200),
        pointer: 11,
      );
      final second = await tester.startGesture(
        const Offset(300, 200),
        pointer: 12,
      );
      final scale = camera.scale;
      await second.moveTo(const Offset(340, 200));
      expect(camera.scale, greaterThan(scale));
      await second.up();
      await first.moveTo(const Offset(130, 200));
      await first.up();
      expect(cancellations, 1);
      expect(releases, 0);
      await tester.tapAt(const Offset(100, 200));
      expect(releases, 1);
    },
  );

  testWidgets('Mouse middle-button drag navigates without entering a tool', (
    tester,
  ) async {
    final camera = BimViewportController();
    addTearDown(camera.dispose);
    var downs = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ArchitectViewport(
          controller: camera,
          singlePointerPan: false,
          isDraggingHandle: () => false,
          onToolDown: (_) => downs++,
          onToolMove: (_) {},
          onToolHover: (_) {},
          onToolUp: (_) {},
          onToolCancel: () {},
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    final original = camera.translation;
    final gesture = await tester.startGesture(
      const Offset(100, 200),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await gesture.moveBy(const Offset(30, 20));
    await gesture.up();
    expect(camera.translation, original + const Offset(30, 20));
    expect(downs, 0);
  });

  testWidgets('Trackpad cumulative scaling does not compound previous scale', (
    tester,
  ) async {
    final camera = BimViewportController();
    addTearDown(camera.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ArchitectViewport(
          controller: camera,
          singlePointerPan: false,
          isDraggingHandle: () => false,
          onToolDown: (_) {},
          onToolMove: (_) {},
          onToolHover: (_) {},
          onToolUp: (_) {},
          onToolCancel: () {},
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    const position = Offset(200, 200);
    final scale = camera.scale;
    await tester.sendEventToBinding(
      const PointerPanZoomStartEvent(pointer: 99, position: position),
    );
    await tester.sendEventToBinding(
      const PointerPanZoomUpdateEvent(
        pointer: 99,
        position: position,
        scale: 2,
      ),
    );
    await tester.sendEventToBinding(
      const PointerPanZoomUpdateEvent(
        pointer: 99,
        position: position,
        scale: 3,
      ),
    );
    await tester.sendEventToBinding(
      const PointerPanZoomEndEvent(pointer: 99, position: position),
    );
    expect(camera.scale, closeTo(scale * 3, 1e-9));
  });

  testWidgets(
    'Temporary pan mode pans on mouse left drag without firing tool callbacks',
    (tester) async {
      final camera = BimViewportController();
      addTearDown(camera.dispose);
      var spaceHeld = true;
      var downs = 0;
      var moves = 0;
      var ups = 0;
      var cancels = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ArchitectViewport(
            controller: camera,
            singlePointerPan: false,
            isTemporaryPanActive: () => spaceHeld,
            isDraggingHandle: () => false,
            onToolDown: (_) => downs++,
            onToolMove: (_) => moves++,
            onToolHover: (_) {},
            onToolUp: (_) => ups++,
            onToolCancel: () => cancels++,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();

      final initialTranslation = camera.translation;
      final panGesture = await tester.startGesture(
        const Offset(120, 180),
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryMouseButton,
      );
      await panGesture.moveBy(const Offset(45, -25));
      await panGesture.up();
      expect(camera.translation, initialTranslation + const Offset(45, -25));
      expect(downs, 0);
      expect(moves, 0);
      expect(ups, 0);
      expect(cancels, 0);

      spaceHeld = false;
      final drawClick = await tester.startGesture(
        const Offset(160, 200),
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryMouseButton,
      );
      await drawClick.up();
      expect(downs, 1);
      expect(ups, 1);
    },
  );

  testWidgets(
    'Viewport exposes active cursor, switches to grabbing during pan, and notifies exit',
    (tester) async {
      final camera = BimViewportController();
      addTearDown(camera.dispose);
      var tempPan = false;
      var exits = 0;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return ArchitectViewport(
                controller: camera,
                singlePointerPan: false,
                cursor: SystemMouseCursors.precise,
                isTemporaryPanActive: () => tempPan,
                onPointerExit: () => exits++,
                isDraggingHandle: () => false,
                onToolDown: (_) {},
                onToolMove: (_) {},
                onToolHover: (_) {},
                onToolUp: (_) {},
                onToolCancel: () {},
                child: const SizedBox.expand(),
              );
            },
          ),
        ),
      );
      await tester.pump();

      MouseRegion currentRegion() => tester.widget<MouseRegion>(
        find
            .descendant(
              of: find.byType(ArchitectViewport),
              matching: find.byType(MouseRegion),
            )
            .first,
      );

      expect(currentRegion().cursor, SystemMouseCursors.precise);

      rebuild(() => tempPan = true);
      await tester.pump();
      expect(currentRegion().cursor, SystemMouseCursors.grab);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(100, 100));
      await tester.pump();
      await mouse.down(const Offset(100, 100));
      await tester.pump();
      expect(currentRegion().cursor, SystemMouseCursors.grabbing);

      await mouse.up();
      await mouse.removePointer();
      await tester.pump();
      expect(exits, greaterThanOrEqualTo(1));
      expect(currentRegion().cursor, SystemMouseCursors.grab);
    },
  );
}
