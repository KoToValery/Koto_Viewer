import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import 'architect_dialog.dart';

Future<String?> showArchitectRoomNumberDialog(
  BuildContext context,
  String currentNumber,
) => showDialog<String>(
  context: context,
  builder: (_) => _RoomNumberDialog(currentNumber),
);

class _RoomNumberDialog extends StatefulWidget {
  final String currentNumber;

  const _RoomNumberDialog(this.currentNumber);

  @override
  State<_RoomNumberDialog> createState() => _RoomNumberDialogState();
}

class _RoomNumberDialogState extends State<_RoomNumberDialog> {
  late final _controller = TextEditingController.fromValue(
    TextEditingValue(
      text: widget.currentNumber,
      selection: TextSelection(
        baseOffset: 0,
        extentOffset: widget.currentNumber.length,
      ),
    ),
  );

  void _save() {
    final number = _controller.text.trim();
    if (number.isNotEmpty) Navigator.of(context).pop(number);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return architectAlertDialog(
      title: Text(l.architectZoneNumber),
      constraints: const BoxConstraints(maxWidth: 340),
      content: TextField(
        key: const ValueKey('architect-room-number-input'),
        controller: _controller,
        autofocus: true,
        autocorrect: false,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: l.architectZoneNumberPrompt,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.architectZoneCancel),
        ),
        FilledButton(
          onPressed: _controller.text.trim().isEmpty ? null : _save,
          child: Text(l.architectZoneSave),
        ),
      ],
    );
  }
}
