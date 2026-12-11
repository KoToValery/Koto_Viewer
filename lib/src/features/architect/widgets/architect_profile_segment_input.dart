import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import 'architect_dialog.dart';
import 'architect_numeric_keypad.dart';

Future<double?> showArchitectProfileLength(
  BuildContext context, {
  required String title,
  required double metres,
  required ArchitectUnit unit,
  required int decimals,
  double? minimum,
  bool signed = false,
}) async {
  final precision = math.max(decimals, architectNumericDecimals(unit));
  final entered = await ArchitectNumericKeypad.showInputDialog(
    context,
    title: title,
    initialText: formatArchitectNumericValue(
      unit.toUnit(metres),
      decimals: precision,
    ),
    unitLabel: unit.symbol,
    decimals: precision,
    min: minimum == null ? null : unit.toUnit(minimum),
    allowNegative: signed,
    applyLabel: context.l10n.save,
  );
  return entered == null ? null : unit.fromUnit(entered);
}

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
  final entered = await showArchitectProfileLength(
    context,
    title: title,
    metres: delta.distance,
    unit: unit,
    decimals: decimals,
    minimum: minimum,
  );
  if (entered == null) return null;
  final direction = delta.distance > 1e-6
      ? delta / delta.distance
      : const Offset(1, 0);
  return anchor + direction * entered;
}

Future<Offset?> showArchitectProfileDimensions(
  BuildContext context, {
  required String title,
  required String firstLabel,
  required String secondLabel,
  required Offset metres,
  required ArchitectUnit unit,
  required int decimals,
  required double minimum,
  double? secondMinimum,
  double? secondMaximum,
}) async {
  final l = context.l10n;
  final precision = math.max(decimals, architectNumericDecimals(unit));
  final mins = [unit.toUnit(minimum), unit.toUnit(secondMinimum ?? minimum)];
  final max = secondMaximum == null ? null : unit.toUnit(secondMaximum);
  final form = GlobalKey<FormState>();
  final values = [unit.toUnit(metres.dx.abs()), unit.toUnit(metres.dy.abs())];
  return showDialog<Offset>(
    context: context,
    builder: (ctx) => architectAlertDialog(
      title: Text(title),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, label) in [firstLabel, secondLabel].indexed)
              ArchitectNumericFormField(
                title: label,
                decoration: InputDecoration(
                  labelText: label,
                  suffixText: unit.symbol,
                ),
                unitLabel: unit.symbol,
                initialValue: formatArchitectNumericValue(
                  values[index],
                  decimals: precision,
                ),
                decimals: precision,
                min: mins[index],
                max: index == 1 ? max : null,
                validator: (text) {
                  final value = double.tryParse(text ?? '');
                  return value != null &&
                          value.isFinite &&
                          value >= mins[index] &&
                          (index == 0 || max == null || value <= max)
                      ? null
                      : l.roofUiNumericInvalid;
                },
                onSaved: (text) => values[index] = double.parse(text!),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        FilledButton(
          onPressed: () {
            if (!form.currentState!.validate()) return;
            form.currentState!.save();
            Navigator.pop(
              ctx,
              Offset(unit.fromUnit(values[0]), unit.fromUnit(values[1])),
            );
          },
          child: Text(l.save),
        ),
      ],
    ),
  );
}

Future<Offset?> showArchitectProfileCornerInput(
  BuildContext context, {
  required Offset anchor,
  required Offset aim,
  required ArchitectUnit unit,
  required int decimals,
  required double minimum,
}) async {
  final l = context.l10n;
  final delta = aim - anchor;
  final dimensions = await showArchitectProfileDimensions(
    context,
    title: l.architectSheetDimensions,
    firstLabel: l.architectDecorativeWidth,
    secondLabel: l.architectDecorativeHeight,
    metres: delta,
    unit: unit,
    decimals: decimals,
    minimum: minimum,
  );
  if (dimensions == null) return null;
  return anchor +
      Offset(
        delta.dx < 0 ? -dimensions.dx : dimensions.dx,
        delta.dy < 0 ? -dimensions.dy : dimensions.dy,
      );
}
