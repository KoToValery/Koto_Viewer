import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import 'architect_numeric_keypad.dart';
import 'architect_properties_shell.dart';

/// Properties editor for one or more selected [ArchitectPathway] elements,
/// including editable longitudinal slope percentage (override or auto-terrain).
class ArchitectPathwayPropertiesDialog extends StatefulWidget {
  final ArchitectProject project;
  final List<ArchitectPathway> pathways;
  final double terrainSlopePercent;
  final bool Function()? isCurrent;
  final ValueChanged<List<ArchitectPathway>?>? onPreview;
  final bool Function(List<ArchitectPathway> updated) onApply;

  const ArchitectPathwayPropertiesDialog({
    super.key,
    required this.project,
    required this.pathways,
    required this.terrainSlopePercent,
    this.isCurrent,
    this.onPreview,
    required this.onApply,
  });

  @override
  State<ArchitectPathwayPropertiesDialog> createState() =>
      _ArchitectPathwayPropertiesDialogState();
}

class _ArchitectPathwayPropertiesDialogState
    extends State<ArchitectPathwayPropertiesDialog> {
  late final ArchitectPathway _first = widget.pathways.first;
  late ArchitectPavingMaterial _material = _first.material;
  late ArchitectPathwayCurbMode _curbMode = _first.curbMode;
  late PathwayReferenceLine _referenceLine = _first.referenceLine;
  late double? _slopePercent = _first.slopePercent;
  late bool _autoStairs = _first.autoStairs;
  late double _widthMeters = _first.width;
  late double _thicknessMeters = _first.thickness;
  late double _elevationOffsetMeters = _first.elevationOffset;
  late double _curbWidthMeters = _first.curbWidth;
  late double _curbHeightMeters = _first.curbHeight;

  late final TextEditingController _slopeCtrl = TextEditingController(
    text: formatArchitectNumericValue(
      _slopePercent ?? widget.terrainSlopePercent,
      decimals: 2,
    ),
  );
  late final TextEditingController _widthCtrl = TextEditingController(
    text: formatArchitectNumericValue(
      widget.project.units.toUnit(_widthMeters),
      decimals: widget.project.distanceDecimals,
    ),
  );
  late final TextEditingController _thicknessCtrl = TextEditingController(
    text: formatArchitectNumericValue(_thicknessMeters * 100.0, decimals: 1),
  );
  late final TextEditingController _elevOffsetCtrl = TextEditingController(
    text: formatArchitectNumericValue(
      _elevationOffsetMeters * 100.0,
      decimals: 1,
    ),
  );
  late final TextEditingController _curbWidthCtrl = TextEditingController(
    text: formatArchitectNumericValue(_curbWidthMeters * 100.0, decimals: 1),
  );
  late final TextEditingController _curbHeightCtrl = TextEditingController(
    text: formatArchitectNumericValue(_curbHeightMeters * 100.0, decimals: 1),
  );

  bool _dirty = false;

  bool get _hasSegment => widget.pathways.any((p) => p.isSegment);

  @override
  void dispose() {
    _slopeCtrl.dispose();
    _widthCtrl.dispose();
    _thicknessCtrl.dispose();
    _elevOffsetCtrl.dispose();
    _curbWidthCtrl.dispose();
    _curbHeightCtrl.dispose();
    super.dispose();
  }

  List<ArchitectPathway> _buildUpdatedList() {
    return [
      for (final p in widget.pathways)
        () {
          var next = p.copyWith(
            material: _material,
            curbMode: _curbMode,
            width: _widthMeters,
            thickness: _thicknessMeters,
            elevationOffset: _elevationOffsetMeters,
            curbWidth: _curbWidthMeters,
            curbHeight: _curbHeightMeters,
            slopePercent: _slopePercent,
            clearSlopePercent: _slopePercent == null,
            autoStairs: _autoStairs,
          );
          if (next.isSegment && next.referenceLine != _referenceLine) {
            next = next.withReferenceLine(
              _referenceLine,
              preservePosition: true,
            );
          }
          return next;
        }(),
    ];
  }

  void _emitPreview() {
    _dirty = true;
    widget.onPreview?.call(_buildUpdatedList());
  }

  void _applySlopeValue(double? nextSlope, {bool syncText = false}) {
    setState(() {
      _slopePercent = nextSlope?.clamp(-100.0, 100.0);
      if (syncText) {
        final shown = _slopePercent ?? widget.terrainSlopePercent;
        _slopeCtrl.text = formatArchitectNumericValue(shown, decimals: 2);
      }
      _emitPreview();
    });
  }

  double? _tryParseDouble(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty ||
        normalized == '-' ||
        normalized == '+' ||
        normalized == '.') {
      return null;
    }
    return double.tryParse(normalized);
  }

  Future<void> _pickNumeric({
    required String title,
    required double currentValue,
    required String unitLabel,
    required int decimals,
    double? min,
    double? max,
    bool allowNegative = false,
    required ValueChanged<double> onPicked,
  }) async {
    final picked = await BimNumericKeypad.showInputDialog(
      context,
      title: title,
      initialText: formatArchitectNumericValue(currentValue, decimals: decimals),
      unitLabel: unitLabel,
      decimals: decimals,
      min: min,
      max: max,
      allowNegative: allowNegative,
    );
    if (picked != null) onPicked(picked);
  }

  Widget _numericRow({
    required Key fieldKey,
    required String label,
    required TextEditingController controller,
    required String suffix,
    required ValueChanged<double> onChangedValue,
    required VoidCallback onKeypad,
    String? helperText,
    Widget? trailingAction,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            key: fieldKey,
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(
              labelText: label,
              suffixText: suffix,
              helperText: helperText,
              helperMaxLines: 2,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onChanged: (txt) {
              final parsed = _tryParseDouble(txt);
              if (parsed != null) onChangedValue(parsed);
            },
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onKeypad,
          icon: const Icon(Icons.calculate_outlined, size: 20),
        ),
        ?trailingAction,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final units = widget.project.units;
    final dec = widget.project.distanceDecimals;
    final totalLengthMeters = widget.pathways.fold<double>(
      0.0,
      (sum, p) => sum + p.centerlineLength,
    );
    final effectiveSlope = _slopePercent ?? widget.terrainSlopePercent;
    final riseMeters = totalLengthMeters * (effectiveSlope / 100.0);
    final risePrefix = riseMeters >= 0 ? '+' : '';
    final riseText =
        '$risePrefix${units.toUnit(riseMeters).toStringAsFixed(dec)} ${units.symbol}';
    final lenText =
        '${units.toUnit(totalLengthMeters).toStringAsFixed(dec)} ${units.symbol}';

    return ArchitectPropertiesDialog(
      key: const ValueKey('architect-pathway-properties-dialog'),
      title: Text(l.architectToolPathway),
      isDirty: () => _dirty,
      onSave: () {
        if (widget.onApply(_buildUpdatedList())) {
          Navigator.of(context).pop();
        }
      },
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_hasSegment) ...[
                _numericRow(
                  fieldKey: const ValueKey('architect-pathway-prop-slope'),
                  label: l.architectPathwaySlopePercent,
                  controller: _slopeCtrl,
                  suffix: '%',
                  helperText: _slopePercent == null
                      ? l.architectPathwaySlopeAutoHint(
                          widget.terrainSlopePercent.toStringAsFixed(2),
                        )
                      : null,
                  onChangedValue: (v) => _applySlopeValue(v),
                  onKeypad: () => _pickNumeric(
                    title: l.architectPathwaySlopePercent,
                    currentValue: effectiveSlope,
                    unitLabel: '%',
                    decimals: 2,
                    min: -100.0,
                    max: 100.0,
                    allowNegative: true,
                    onPicked: (v) => _applySlopeValue(v, syncText: true),
                  ),
                  trailingAction: _slopePercent == null
                      ? null
                      : Tooltip(
                          message: l.architectPathwaySlopeAutoReset,
                          child: IconButton(
                            key: const ValueKey(
                              'architect-pathway-prop-slope-reset',
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                _applySlopeValue(null, syncText: true),
                            icon: const Icon(Icons.restart_alt, size: 20),
                          ),
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  l.architectPathwaySlopeSummary(lenText, riseText),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SwitchListTile.adaptive(
                  key: const ValueKey('architect-pathway-prop-auto-stairs'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text('${l.architectPathwayAutoSteps} (>5%)'),
                  value: _autoStairs,
                  onChanged: (v) {
                    setState(() {
                      _autoStairs = v;
                      _emitPreview();
                    });
                  },
                ),
                const SizedBox(height: 6),
              ],
              DropdownButtonFormField<ArchitectPavingMaterial>(
                key: const ValueKey('architect-pathway-prop-material'),
                initialValue: _material,
                isDense: true,
                decoration: InputDecoration(
                  labelText: l.architectPathwayMaterialLabel,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final m in ArchitectPavingMaterial.values)
                    DropdownMenuItem(value: m, child: Text(m.label(l))),
                ],
                onChanged: (next) {
                  if (next == null) return;
                  setState(() {
                    _material = next;
                    _emitPreview();
                  });
                },
              ),
              const SizedBox(height: 12),
              _numericRow(
                fieldKey: const ValueKey('architect-pathway-prop-width'),
                label: l.architectPathwayWidth,
                controller: _widthCtrl,
                suffix: units.symbol,
                onChangedValue: (v) {
                  final meters = units.fromUnit(v);
                  if (meters < 0.20) return;
                  setState(() {
                    _widthMeters = meters.clamp(0.40, 12.0);
                    _emitPreview();
                  });
                },
                onKeypad: () => _pickNumeric(
                  title: l.architectPathwayWidth,
                  currentValue: units.toUnit(_widthMeters),
                  unitLabel: units.symbol,
                  decimals: dec,
                  min: units.toUnit(0.40),
                  max: units.toUnit(12.0),
                  onPicked: (v) {
                    setState(() {
                      _widthMeters = units.fromUnit(v).clamp(0.40, 12.0);
                      _widthCtrl.text = formatArchitectNumericValue(
                        units.toUnit(_widthMeters),
                        decimals: dec,
                      );
                      _emitPreview();
                    });
                  },
                ),
              ),
              const SizedBox(height: 12),
              if (_hasSegment) ...[
                DropdownButtonFormField<PathwayReferenceLine>(
                  key: const ValueKey('architect-pathway-prop-refline'),
                  initialValue: _referenceLine,
                  isDense: true,
                  decoration: InputDecoration(
                    labelText: l.architectWallLeadingLine,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final r in PathwayReferenceLine.values)
                      DropdownMenuItem(value: r, child: Text(r.label(l))),
                  ],
                  onChanged: (next) {
                    if (next == null) return;
                    setState(() {
                      _referenceLine = next;
                      _emitPreview();
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<ArchitectPathwayCurbMode>(
                key: const ValueKey('architect-pathway-prop-curbmode'),
                initialValue: _curbMode,
                isDense: true,
                decoration: InputDecoration(
                  labelText: l.architectPathwayCurb,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final c in ArchitectPathwayCurbMode.values)
                    DropdownMenuItem(value: c, child: Text(c.label(l))),
                ],
                onChanged: (next) {
                  if (next == null) return;
                  setState(() {
                    _curbMode = next;
                    _emitPreview();
                  });
                },
              ),
              if (_curbMode != ArchitectPathwayCurbMode.none) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey(
                          'architect-pathway-prop-curb-width',
                        ),
                        controller: _curbWidthCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l.architectPathwayCurbWidth,
                          suffixText: 'cm',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (txt) {
                          final v = _tryParseDouble(txt);
                          if (v != null && v >= 4 && v <= 40) {
                            setState(() {
                              _curbWidthMeters = v / 100.0;
                              _emitPreview();
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const ValueKey(
                          'architect-pathway-prop-curb-height',
                        ),
                        controller: _curbHeightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l.architectPathwayCurbHeight,
                          suffixText: 'cm',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (txt) {
                          final v = _tryParseDouble(txt);
                          if (v != null && v >= 0 && v <= 50) {
                            setState(() {
                              _curbHeightMeters = v / 100.0;
                              _emitPreview();
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('architect-pathway-prop-thickness'),
                      controller: _thicknessCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l.architectPathwayThickness,
                        suffixText: 'cm',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (txt) {
                        final v = _tryParseDouble(txt);
                        if (v != null && v >= 2 && v <= 80) {
                          setState(() {
                            _thicknessMeters = v / 100.0;
                            _emitPreview();
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('architect-pathway-prop-elev-offset'),
                      controller: _elevOffsetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l.architectPathwayElevationOffset,
                        suffixText: 'cm',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (txt) {
                        final v = _tryParseDouble(txt);
                        if (v != null && v >= -50 && v <= 150) {
                          setState(() {
                            _elevationOffsetMeters = math.max(-0.50, v / 100.0);
                            _emitPreview();
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            widget.onPreview?.call(null);
            Navigator.of(context).pop();
          },
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const ValueKey('architect-pathway-prop-apply'),
          onPressed: () {
            if (widget.onApply(_buildUpdatedList())) {
              Navigator.of(context).pop();
            }
          },
          child: Text(l.applyAction),
        ),
      ],
    );
  }
}
