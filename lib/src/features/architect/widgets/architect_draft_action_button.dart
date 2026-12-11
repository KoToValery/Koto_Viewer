import 'package:flutter/material.dart';

import '../../../core/icons/app_icon.dart';

/// Compact cancel and confirm controls for staged architectural commands.
class ArchitectDraftActionButton extends StatelessWidget {
  final Key? buttonKey;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool confirm;
  final bool columnCancel;

  const ArchitectDraftActionButton({
    super.key,
    this.buttonKey,
    required this.tooltip,
    required this.onPressed,
    this.confirm = false,
    this.columnCancel = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
      style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: SizedBox.square(
        dimension: 40,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            key: buttonKey == const ValueKey('architect-draft-cancel')
                ? const ValueKey('architect-draft-cancel-mark')
                : null,
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: !enabled
                  ? colors.surfaceContainerHighest
                  : confirm
                  ? const Color(0xFF16A34A)
                  : columnCancel
                  ? Colors.white
                  : colors.secondaryContainer,
            ),
            child: AppIcon(
              confirm ? AppIconId.confirm : AppIconId.close,
              size: confirm ? 16 : 13,
              color: !enabled
                  ? colors.onSurface.withValues(alpha: .38)
                  : confirm
                  ? Colors.white
                  : columnCancel
                  ? Colors.red
                  : colors.onSecondaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}
