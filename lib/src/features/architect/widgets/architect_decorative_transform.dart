import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../services/architect_command_controller.dart';
import '../services/architect_projection_editing.dart';
import 'architect_dialog.dart';
import 'architect_numeric_keypad.dart';

/// Edits the finished solid in the supplied drawing plane.
Future<void> transformArchitectDecorative(
  BuildContext context,
  ArchitectCommandController controller,
  String id, {
  required bool rotate,
  Offset? viewRight,
}) async {
  final document = controller.project;
  final l = context.l10n;
  final double? degrees;
  final bool? verticalAxis;
  if (rotate) {
    degrees = await ArchitectNumericKeypad.showInputDialog(
      context,
      title: l.architectRadialRotate,
      initialText: '0',
      unitLabel: '°',
      decimals: 2,
      allowNegative: true,
      applyLabel: l.save,
    );
    if (degrees == null || !degrees.isFinite || degrees % 360 == 0) return;
    verticalAxis = null;
  } else {
    degrees = null;
    verticalAxis = await showDialog<bool>(
      context: context,
      builder: (context) => architectAlertDialog(
        title: Text(l.architectMirrorMove),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('decorative-mirror-vertical'),
              title: Text(l.architectMirrorAxisVertical),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              key: const ValueKey('decorative-mirror-horizontal'),
              title: Text(l.architectMirrorAxisHorizontal),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
        ],
      ),
    );
    if (verticalAxis == null) return;
  }
  if (!context.mounted || !identical(document, controller.project)) return;
  final ref = ArchitectProjectionEditing.find(controller.project, id);
  if (ref == null || !ref.isDecorative) return;
  final element = ref.storey.decorativeElements.firstWhere((e) => e.id == id);
  controller.execute(
    UpdateArchitectDecorativeElement(
      storeyId: ref.storey.id,
      element: element.transformedInView(
        viewRight ?? element.tangent,
        radians: degrees == null ? null : degrees * math.pi / 180,
        verticalMirror: verticalAxis,
      ),
    ),
  );
}
