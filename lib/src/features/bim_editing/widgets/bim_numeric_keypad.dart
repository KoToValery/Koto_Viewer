import 'package:kotoview/src/core/icons/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../properties/bim_numeric_rule.dart';
import '../../../core/l10n/l10n_extensions.dart';

class BimNumericKeypad extends StatelessWidget {
  final ValueChanged<String> onKey;
  final String keyPrefix;
  final int decimals;
  const BimNumericKeypad({
    super.key,
    required this.onKey,
    this.keyPrefix = 'wall-key',
    this.decimals = 2,
  });

  /// Opens a compact dialog with [BimNumericKeypad] where the first pressed digit
  /// overwrites the existing displayed value directly without prior deletion.
  static Future<double?> showInputDialog(
    BuildContext context, {
    required String title,
    String initialText = '',
    String? unitLabel,
    int decimals = 2,
    bool allowNegative = false,
    double? min,
    double? max,
    double? stepDelta,
    String? Function(double)? validate,
    String? cancelLabel,
    String? applyLabel,
    Key? inputKey,
    String keyPrefix = 'bim-number-key',
  }) => showDialog<double>(
    context: context,
    builder: (_) => _BimNumericInputDialog(
      title: title,
      initialText: initialText,
      unitLabel: unitLabel,
      decimals: decimals,
      allowNegative: allowNegative,
      min: min,
      max: max,
      stepDelta: stepDelta,
      validate: validate,
      cancelLabel: cancelLabel,
      applyLabel: applyLabel,
      inputKey: inputKey,
      keyPrefix: keyPrefix,
    ),
  );

  static final Map<LogicalKeyboardKey, String> _digitKeys = {
    LogicalKeyboardKey.digit0: '0',
    LogicalKeyboardKey.digit1: '1',
    LogicalKeyboardKey.digit2: '2',
    LogicalKeyboardKey.digit3: '3',
    LogicalKeyboardKey.digit4: '4',
    LogicalKeyboardKey.digit5: '5',
    LogicalKeyboardKey.digit6: '6',
    LogicalKeyboardKey.digit7: '7',
    LogicalKeyboardKey.digit8: '8',
    LogicalKeyboardKey.digit9: '9',
  };

  static final Map<LogicalKeyboardKey, String> _numpadDigitKeys = {
    LogicalKeyboardKey.numpad0: '0',
    LogicalKeyboardKey.numpad1: '1',
    LogicalKeyboardKey.numpad2: '2',
    LogicalKeyboardKey.numpad3: '3',
    LogicalKeyboardKey.numpad4: '4',
    LogicalKeyboardKey.numpad5: '5',
    LogicalKeyboardKey.numpad6: '6',
    LogicalKeyboardKey.numpad7: '7',
    LogicalKeyboardKey.numpad8: '8',
    LogicalKeyboardKey.numpad9: '9',
  };

  static bool isConfirmKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter;

  static bool isCancelKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.escape;

  static bool isClearKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.delete;

  static String? keyFromEvent(
    KeyEvent event, {
    bool allowNegative = false,
    int decimals = 2,
  }) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return null;
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return null;
    }
    final key = event.logicalKey;
    final numpadDigit = _numpadDigitKeys[key];
    if (numpadDigit != null) return numpadDigit;
    if (!HardwareKeyboard.instance.isShiftPressed) {
      final digit = _digitKeys[key];
      if (digit != null) return digit;
    }
    if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.comma ||
        key == LogicalKeyboardKey.numpadDecimal) {
      return decimals > 0 ? '.' : null;
    }
    if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      return allowNegative ? '±' : null;
    }
    if (key == LogicalKeyboardKey.backspace) return '⌫';
    final ch = event.character;
    if (ch == null) return null;
    if (RegExp(r'^[0-9]$').hasMatch(ch)) return ch;
    if ((ch == '.' || ch == ',') && decimals > 0) return '.';
    if (allowNegative && ch == '-') return '±';
    return null;
  }

  static String edit(String? input, String key, {int decimals = 2}) {
    var value = input ?? '';
    if (key == '±') {
      return value.startsWith('-') ? value.substring(1) : '-$value';
    }
    if (key == '⌫') {
      return value.isEmpty ? '' : value.substring(0, value.length - 1);
    }
    if (key == '.') {
      if (decimals == 0) return value;
      return value.contains('.') ? value : '${value.isEmpty ? '0' : value}.';
    }
    if (value.length >= 10 ||
        (value.contains('.') && value.split('.').last.length >= decimals)) {
      return value;
    }
    return value + key;
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final row in const [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
        ['.', '0', '⌫'],
      ])
        Row(
          children: [
            for (final key in row)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: SizedBox(
                    height: 40,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      key: ValueKey('$keyPrefix-$key'),
                      onPressed: key == '.' && decimals == 0
                          ? null
                          : () => onKey(key),
                      child: key == '⌫'
                          ? AppIcon(
                              AppIconId.backspace,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 20,
                            )
                          : Text(
                              key,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 18,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
          ],
        ),
    ],
  );
}

class _BimNumericInputDialog extends StatefulWidget {
  final String title;
  final String initialText;
  final String? unitLabel;
  final int decimals;
  final bool allowNegative;
  final double? min;
  final double? max;
  final double? stepDelta;
  final String? Function(double)? validate;
  final String? cancelLabel;
  final String? applyLabel;
  final Key? inputKey;
  final String keyPrefix;

  const _BimNumericInputDialog({
    required this.title,
    required this.initialText,
    this.unitLabel,
    required this.decimals,
    required this.allowNegative,
    this.min,
    this.max,
    this.stepDelta,
    this.validate,
    this.cancelLabel,
    this.applyLabel,
    this.inputKey,
    required this.keyPrefix,
  });

  @override
  State<_BimNumericInputDialog> createState() => _BimNumericInputDialogState();
}

class _BimNumericInputDialogState extends State<_BimNumericInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );
  // Remains null until the first keypad/key entry so the first digit replaces
  // the pre-filled value directly without requiring manual deletion.
  String? _input;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _press(String key) {
    setState(() {
      _input = BimNumericKeypad.edit(
        _input,
        key,
        decimals: widget.decimals,
      );
      _controller.value = TextEditingValue(
        text: _input!,
        selection: TextSelection.collapsed(offset: _input!.length),
      );
    });
  }

  double? _parsedValue() {
    final v = const BimNumericRule().parse(_controller.text);
    if (v == null || !v.isFinite) return null;
    if (!widget.allowNegative && v < 0) return null;
    if (widget.min != null && v < widget.min! - 1e-9) return null;
    if (widget.max != null && v > widget.max! + 1e-9) return null;
    if (widget.validate != null && widget.validate!(v) != null) return null;
    return v;
  }

  void _nudge(double delta) {
    final current = const BimNumericRule().parse(_controller.text) ?? 0.0;
    var next = current + delta;
    if (!widget.allowNegative && next < 0) next = 0.0;
    if (widget.min != null && next < widget.min!) next = widget.min!;
    if (widget.max != null && next > widget.max!) next = widget.max!;
    final formatted = _trimZeros(next, widget.decimals);
    setState(() {
      _input = null;
      _controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  static String _trimZeros(double v, int decimals) {
    final fixed = v.toStringAsFixed(decimals);
    if (!fixed.contains('.')) return fixed;
    final trimmed = fixed.replaceAll(RegExp(r'\.?0+$'), '');
    return trimmed.isEmpty || trimmed == '-0' ? '0' : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsedValue();
    final stepDelta = widget.stepDelta;
    final stepText = stepDelta != null && stepDelta > 0
        ? _trimZeros(stepDelta, widget.decimals)
        : null;
    final validationMsg = () {
      final raw = const BimNumericRule().parse(_controller.text);
      if (raw == null || !raw.isFinite) return null;
      return widget.validate?.call(raw);
    }();
    final l = context.l10n;
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        if (BimNumericKeypad.isCancelKey(event.logicalKey)) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        if (BimNumericKeypad.isConfirmKey(event.logicalKey)) {
          final currentParsed = _parsedValue();
          if (currentParsed != null) Navigator.of(context).pop(currentParsed);
          return KeyEventResult.handled;
        }
        if (BimNumericKeypad.isClearKey(event.logicalKey)) {
          setState(() {
            _input = '';
            _controller.clear();
          });
          return KeyEventResult.handled;
        }
        final mapped = BimNumericKeypad.keyFromEvent(
          event,
          allowNegative: widget.allowNegative,
          decimals: widget.decimals,
        );
        if (mapped == null) return KeyEventResult.ignored;
        if (mapped == '⌫' || mapped == '±') {
          _input ??= _controller.text;
        }
        _press(mapped);
        return KeyEventResult.handled;
      },
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        actionsPadding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        constraints: const BoxConstraints(maxWidth: 300),
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: widget.inputKey ?? const ValueKey('bim-numeric-dialog-input'),
                controller: _controller,
                readOnly: true,
                showCursor: true,
                keyboardType: TextInputType.none,
                decoration: InputDecoration(
                  isDense: true,
                  suffixText: widget.unitLabel,
                  errorText: validationMsg,
                ),
                onChanged: (text) => setState(() => _input = text),
              ),
              if (stepDelta != null && stepDelta > 0 && stepText != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('bim-numeric-step-minus'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _nudge(-stepDelta),
                        child: Text('-$stepText${widget.unitLabel ?? ''}'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('bim-numeric-step-plus'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _nudge(stepDelta),
                        child: Text('+$stepText${widget.unitLabel ?? ''}'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              BimNumericKeypad(
                keyPrefix: widget.keyPrefix,
                decimals: widget.decimals,
                onKey: _press,
              ),
              if (widget.allowNegative)
                TextButton(
                  onPressed: () {
                    _input ??= _controller.text;
                    _press('±');
                  },
                  child: const Text('±'),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(widget.cancelLabel ?? l.cancel),
          ),
          FilledButton(
            key: const ValueKey('bim-numeric-dialog-apply'),
            onPressed: parsed != null ? () => Navigator.of(context).pop(parsed) : null,
            child: Text(widget.applyLabel ?? l.applyAction),
          ),
        ],
      ),
    );
  }
}
