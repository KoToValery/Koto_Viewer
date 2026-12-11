import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import 'architect_numeric_keypad.dart';

/// Keeps the aimed direction and applies the entered length without re-snapping.
Future<Offset?> showArchitectProfileSegmentInput(
  BuildContext context, {
  required String title,
  required Offset anchor,
  required Offset aim,
  required ArchitectUnit unit,
  required int decimals,
  double minimum = .0001,
}) async {
  final delta = aim - anchor;
  final precision = math.max(decimals, architectNumericDecimals(unit));
  final entered = await ArchitectNumericKeypad.showInputDialog(
    context,
    title: title,
    initialText: formatArchitectNumericValue(
      unit.toUnit(delta.distance),
      decimals: precision,
    ),
    unitLabel: unit.symbol,
    decimals: precision,
    min: unit.toUnit(minimum),
    applyLabel: context.l10n.save,
  );
  if (entered == null) return null;
  final direction = delta.distance > 1e-6
      ? delta / delta.distance
      : const Offset(1, 0);
  return anchor + direction * unit.fromUnit(entered);
}
