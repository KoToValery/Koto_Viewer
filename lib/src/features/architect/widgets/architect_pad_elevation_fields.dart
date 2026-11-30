import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/properties/bim_distance_unit.dart';
import 'architect_numeric_keypad.dart';

/// Both inputs edit the same Z in metres, relative to the building datum.
class ArchitectPadElevationFields extends StatelessWidget {
  final BimDistanceUnit unit;
  final double datum;
  final double elevation;
  final ValueChanged<double> onChanged;

  const ArchitectPadElevationFields({
    super.key,
    required this.unit,
    required this.datum,
    required this.elevation,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget field(String key, String title, double offset) {
      final value = formatArchitectNumericValue(
        unit.toUnit(elevation + offset),
        decimals: 3,
      );
      return ListTile(
        key: ValueKey(key),
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        trailing: Text('$value ${unit.symbol}'),
        onTap: () async {
          final picked = await BimNumericKeypad.showInputDialog(
            context,
            title: title,
            initialText: value,
            unitLabel: unit.symbol,
            decimals: 3,
            allowNegative: true,
          );
          if (context.mounted && picked != null) {
            onChanged(
              double.parse((unit.fromUnit(picked) - offset).toStringAsFixed(4)),
            );
          }
        },
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        field(
          'architect-terrain-prop-pad-absolute-elevation',
          l.architectTerrainAbsoluteElevation,
          datum,
        ),
        field(
          'architect-terrain-prop-pad-elevation',
          l.architectTerrainPadRelativeElevation,
          0,
        ),
      ],
    );
  }
}
