import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/widgets/bim_numeric_keypad.dart';
import '../models/architect_project.dart';

class ArchitectOpeningDimensions extends StatelessWidget {
  const ArchitectOpeningDimensions({
    super.key,
    required this.isDoor,
    required this.width,
    required this.height,
    required this.sill,
    required this.onWidth,
    required this.onHeight,
    required this.onSill,
    this.compact = false,
  });

  final bool isDoor;
  final double width, height, sill;
  final ValueChanged<double>? onWidth, onHeight, onSill;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final kind = isDoor ? 'door' : 'window';
    final textStyle = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 12,
    );
    Widget field(
      String name,
      String label,
      String shortLabel,
      double value,
      double min,
      double max,
      ValueChanged<double>? onChanged,
    ) {
      final chip = architectNumericKeypadChip(
        context,
        key: ValueKey('$kind-$name-input'),
        label: label,
        shortLabel: compact ? shortLabel : null,
        displayValue: value * 100,
        unitLabel: 'cm',
        min: min,
        max: max,
        onChanged: onChanged == null ? null : (cm) => onChanged(cm / 100),
      );
      if (compact) return chip;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Text(label, style: textStyle),
            ),
          ),
          chip,
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: compact ? 4 : 10,
      children: [
        field(
          'width',
          isDoor ? l.architectDoorWidth : l.architectWindowWidth,
          l.architectOpeningWidthShort,
          width,
          isDoor ? 30 : 20,
          isDoor ? 600 : 1000,
          onWidth,
        ),
        field(
          'height',
          isDoor ? l.architectDoorHeight : l.architectWindowHeight,
          l.architectOpeningHeightShort,
          height,
          isDoor ? 100 : 20,
          500,
          onHeight,
        ),
        field(
          'sill',
          isDoor ? l.architectDoorSill : l.architectWindowSill,
          l.architectOpeningSillShort,
          sill,
          0,
          300,
          onSill,
        ),
      ],
    );
  }
}

Widget architectNumericKeypadChip(
  BuildContext context, {
  Key? key,
  required String label,
  String? shortLabel,
  required double displayValue,
  required String unitLabel,
  String? chipSuffix,
  int decimals = 1,
  required double min,
  required double max,
  bool allowNegative = false,
  bool warning = false,
  String? warningTooltip,
  required ValueChanged<double>? onChanged,
}) {
  final l10n = context.l10n;
  final colors = Theme.of(context).colorScheme;
  final formatted = ArchitectUnit.trimZeros(
    displayValue.toStringAsFixed(decimals),
  );
  final suffix = chipSuffix ?? ' $unitLabel';
  final valueText = '$formatted$suffix';
  final chip = ActionChip(
    key: key,
    side: warning ? BorderSide(color: colors.error, width: 1.3) : null,
    backgroundColor: warning
        ? colors.errorContainer.withValues(alpha: 0.72)
        : null,
    padding: shortLabel == null ? null : EdgeInsets.zero,
    labelPadding: shortLabel == null
        ? null
        : const EdgeInsets.symmetric(horizontal: 6),
    labelStyle: shortLabel == null
        ? null
        : Theme.of(context).textTheme.labelMedium,
    label: warning
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_amber_rounded, size: 15, color: colors.error),
              const SizedBox(width: 4),
              Text(
                '$formatted$suffix',
                style: TextStyle(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          )
        : Text(shortLabel == null ? valueText : '$shortLabel $valueText'),
    onPressed: onChanged == null
        ? null
        : () async {
            final entered = await BimNumericKeypad.showInputDialog(
              context,
              title: label,
              initialText: formatted,
              unitLabel: unitLabel,
              decimals: decimals,
              allowNegative: allowNegative,
              min: min,
              max: max,
              cancelLabel: l10n.cancel,
              applyLabel: l10n.applyAction,
            );
            if (entered != null) {
              onChanged(entered);
            }
          },
    visualDensity: VisualDensity.compact,
  );
  if (shortLabel != null) {
    return Tooltip(message: '$label $valueText', child: chip);
  }
  if (warning && warningTooltip != null) {
    return Tooltip(message: warningTooltip, child: chip);
  }
  return chip;
}
