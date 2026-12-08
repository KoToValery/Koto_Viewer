import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_elevation.dart';
import '../models/architect_project.dart';
import '../rendering/architect_elevation_markers.dart';
import 'architect_dialog.dart';
import 'architect_elevation_labels.dart';
import 'architect_numeric_keypad.dart';

Future<ArchitectNorthSymbol?> showArchitectNorthProperties(
  BuildContext context,
  ArchitectProject project,
) => showDialog<ArchitectNorthSymbol>(
  context: context,
  builder: (_) => _NorthDialog(project: project),
);

enum ArchitectNorthAction { properties, drag, move, scale }

Future<ArchitectNorthAction?> showArchitectNorthMenu(
  BuildContext context,
  Offset position,
) {
  final l = context.l10n;
  final overlay =
      Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
  return showMenu<ArchitectNorthAction>(
    context: context,
    position: RelativeRect.fromSize(
      overlay.globalToLocal(position) & Size.zero,
      overlay.size,
    ),
    items: [
      PopupMenuItem(
        value: ArchitectNorthAction.properties,
        child: Text(l.commandIconProperties),
      ),
      PopupMenuItem(
        value: ArchitectNorthAction.drag,
        child: Text(l.architectRadialMove),
      ),
      PopupMenuItem(
        value: ArchitectNorthAction.move,
        child: Text(l.architectSelectionMove),
      ),
      PopupMenuItem(
        value: ArchitectNorthAction.scale,
        child: Text(l.architectSheetScale),
      ),
    ],
  );
}

Future<ArchitectNorthSymbol?> showArchitectNorthScale(
  BuildContext context,
  ArchitectNorthSymbol symbol,
) async {
  final input = TextEditingController(text: symbol.scale.toString());
  ArchitectNorthSymbol? result;
  try {
    await openArchitectNumericKeypad(
      context: context,
      controller: input,
      title: context.l10n.architectSheetScale,
      min: ArchitectNorthSymbol.minScale,
      max: ArchitectNorthSymbol.maxScale,
      decimals: 2,
      onApplied: (text) => result = symbol.copyWith(scale: double.parse(text)),
    );
    return result;
  } finally {
    input.dispose();
  }
}

class _NorthPreview extends CustomPainter {
  final ArchitectProject project;
  final AppLocalizations l;
  final String? fontFamily;
  _NorthPreview(this.project, this.l, this.fontFamily);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 + 8);
    drawArchitectElevationMarkers(
      canvas,
      project,
      math.max(1.0, project.northSymbol!.scale),
      Colors.blueGrey,
      l,
      fontFamily: fontFamily,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NorthPreview oldDelegate) => true;
}

class _NorthDialog extends StatefulWidget {
  final ArchitectProject project;
  const _NorthDialog({required this.project});
  @override
  State<_NorthDialog> createState() => _NorthDialogState();
}

class _NorthDialogState extends State<_NorthDialog> {
  late double degrees;
  late ArchitectNorthTemplate template = symbol.template;
  late double scale = symbol.scale;
  late final TextEditingController input;
  final form = GlobalKey<FormState>();
  ArchitectNorthSymbol get symbol => widget.project.northSymbol!;

  ArchitectNorthSymbol get draft => symbol.copyWith(
    angle: degrees * math.pi / 180,
    template: template,
    scale: scale,
  );

  @override
  void initState() {
    super.initState();
    degrees = (symbol.angle * 180 / math.pi) % 360;
    input = TextEditingController(text: degrees.toStringAsFixed(1));
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return architectAlertDialog(
      title: Text(l.architectNorth),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.architectNorthHelp),
                DropdownButtonFormField<ArchitectNorthTemplate>(
                  key: const ValueKey('architect-north-template'),
                  initialValue: template,
                  decoration: InputDecoration(
                    labelText: l.architectNorthTemplate,
                  ),
                  items: [
                    for (final value in ArchitectNorthTemplate.values)
                      DropdownMenuItem(
                        value: value,
                        child: Text(switch (value) {
                          ArchitectNorthTemplate.compass =>
                            l.architectNorthCompass,
                          ArchitectNorthTemplate.arrow => l.architectNorthArrow,
                          ArchitectNorthTemplate.diamond =>
                            l.architectNorthDiamond,
                        }),
                      ),
                  ],
                  onChanged: (value) => setState(() => template = value!),
                ),
                ArchitectNumericFormField(
                  fieldKey: const ValueKey('architect-north-scale'),
                  title: l.architectSheetScale,
                  initialValue: symbol.scale.toString(),
                  min: ArchitectNorthSymbol.minScale,
                  max: ArchitectNorthSymbol.maxScale,
                  decimals: 2,
                  decoration: InputDecoration(labelText: l.architectSheetScale),
                  validator: (value) =>
                      validScale(value) == null ? l.propertiesInvalid : null,
                  onChanged: (value) {
                    if (validScale(value) case final parsed?) {
                      setState(() => scale = parsed);
                    }
                  },
                ),
                TextFormField(
                  key: const ValueKey('architect-north-angle'),
                  controller: input,
                  decoration: InputDecoration(
                    label: Tooltip(
                      message: l.architectNorthAngleHelp,
                      child: Text(l.architectNorthAngle),
                    ),
                    suffixText: '°',
                  ),
                  keyboardType: TextInputType.none,
                  onTap: () => openArchitectNumericKeypad(
                    context: context,
                    controller: input,
                    title: l.architectNorthAngle,
                    unitLabel: '°',
                    decimals: 2,
                    allowNegative: true,
                    onApplied: (value) {
                      final parsed = double.tryParse(
                        value.replaceAll(',', '.'),
                      );
                      if (parsed != null && parsed.isFinite) {
                        setState(() => degrees = parsed % 360);
                      }
                    },
                  ),
                  validator: (value) =>
                      double.tryParse(
                            (value ?? '').replaceAll(',', '.'),
                          )?.isFinite ==
                          true
                      ? null
                      : l.architectNorthInvalidAngle,
                  onChanged: (value) {
                    final parsed = double.tryParse(value.replaceAll(',', '.'));
                    if (parsed != null && parsed.isFinite) {
                      setState(() => degrees = parsed % 360);
                    }
                  },
                ),
                Slider(
                  key: const ValueKey('architect-north-slider'),
                  value: degrees,
                  min: 0,
                  max: 360,
                  onChanged: (value) => setState(() {
                    degrees = value;
                    input.text = value.toStringAsFixed(1);
                  }),
                ),
                SizedBox(
                  height: 100,
                  child: CustomPaint(
                    size: const Size(100, 100),
                    painter: _NorthPreview(
                      widget.project.copyWith(
                        elevations: [],
                        sections: [],
                        northSymbol: draft.copyWith(position: Offset.zero),
                      ),
                      l,
                      Theme.of(context).textTheme.bodyMedium?.fontFamily,
                    ),
                  ),
                ),
                for (final e in widget.project.elevations)
                  Text(architectElevationLabel(l, e, degrees * math.pi / 180)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          key: const ValueKey('architect-north-save'),
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(context, draft);
            }
          },
          child: Text(l.save),
        ),
      ],
    );
  }

  double? validScale(String? value) {
    final parsed = double.tryParse((value ?? '').replaceAll(',', '.'));
    return parsed != null &&
            parsed >= ArchitectNorthSymbol.minScale &&
            parsed <= ArchitectNorthSymbol.maxScale
        ? parsed
        : null;
  }
}
