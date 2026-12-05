import 'package:flutter/material.dart';
import 'package:kotoview/src/core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import 'architect_canvas_hint.dart';

/// Independent, touch-friendly actions with optional lightweight context chips.
class ArchitectFloatingCommandOverlay extends StatelessWidget {
  final String label;
  final bool ready;
  final VoidCallback onCancel;
  final VoidCallback? onConfirm;
  final VoidCallback? onSecondaryAction;
  final Key? secondaryKey;
  final AppIconId? secondaryIcon;
  final String? secondaryTooltip;
  final Offset position;
  final Widget? customContent;
  final bool showConfirm;
  final String? confirmTooltip;
  final String? cancelTooltip;
  final Key surfaceKey;
  final double? maxWidth;

  const ArchitectFloatingCommandOverlay({
    super.key,
    this.label = '',
    this.ready = true,
    required this.onCancel,
    this.onConfirm,
    this.onSecondaryAction,
    this.secondaryKey,
    this.secondaryIcon,
    this.secondaryTooltip,
    required this.position,
    this.customContent,
    this.showConfirm = true,
    this.confirmTooltip,
    this.cancelTooltip,
    this.surfaceKey = const ValueKey('architect-floating-command-overlay'),
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hasConfirm = showConfirm && onConfirm != null;
    final hasSecondary = onSecondaryAction != null && secondaryIcon != null;
    final hasContext = label.isNotEmpty || customContent != null;
    final containerWidth = maxWidth ?? MediaQuery.sizeOf(context).width;
    final availableWidth = (containerWidth - position.dx - 8).clamp(
      (hasConfirm ? 100.0 : 48.0) + (hasSecondary ? 52.0 : 0.0),
      double.infinity,
    );
    final contextRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label.isNotEmpty)
          Flexible(
            child: ArchitectCanvasHint(
              message: label,
              maxLines: 1,
              maxWidth: 180,
            ),
          ),
        if (label.isNotEmpty && customContent != null) const SizedBox(width: 4),
        if (customContent != null)
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Material(
                color: const Color(0xF02A333B),
                borderRadius: BorderRadius.circular(7),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: customContent!,
                ),
              ),
            ),
          ),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasSecondary) ...[
          _action(
            key: secondaryKey ?? const ValueKey('architect-command-secondary'),
            discKey: const ValueKey('architect-command-secondary-disc'),
            tooltip: secondaryTooltip ?? '',
            icon: secondaryIcon!,
            color: const Color(0xFF00838F),
            onPressed: onSecondaryAction,
          ),
          const SizedBox(width: 4),
        ],
        _action(
          key: const ValueKey('architect-command-cancel'),
          discKey: const ValueKey('architect-command-cancel-disc'),
          tooltip: cancelTooltip ?? l.cancel,
          icon: AppIconId.close,
          color: const Color(0xFF65737E),
          onPressed: onCancel,
        ),
        if (hasConfirm) ...[
          const SizedBox(width: 4),
          _action(
            key: const ValueKey('architect-command-apply'),
            discKey: const ValueKey('architect-command-apply-disc'),
            tooltip: confirmTooltip ?? l.applyAction,
            icon: AppIconId.confirm,
            color: const Color(0xFF16A34A),
            onPressed: ready ? onConfirm : null,
          ),
        ],
      ],
    );
    return Positioned(
      left: position.dx,
      top: position.dy,
      child: Material(
        key: surfaceKey,
        type: MaterialType.transparency,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: availableWidth),
          child: !hasContext
              ? actions
              : hasConfirm
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [contextRow, const SizedBox(height: 4), actions],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: contextRow),
                    const SizedBox(width: 4),
                    actions,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _action({
    required Key key,
    required Key discKey,
    required String tooltip,
    required AppIconId icon,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    final enabled = onPressed != null;
    return IconButton(
      key: key,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const CircleBorder(),
      ),
      icon: Container(
        key: discKey,
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xF7FFFFFF),
          shape: BoxShape.circle,
          border: Border.all(
            color: enabled
                ? color.withValues(alpha: .27)
                : const Color(0xFFE2E6E9),
            width: .8,
          ),
          boxShadow: [
            if (enabled)
              const BoxShadow(
                color: Color(0x14000000),
                blurRadius: 5,
                offset: Offset(0, 1),
              ),
          ],
        ),
        child: AppIcon(
          icon,
          color: enabled ? color : const Color(0xFFBFC8CD),
          size: icon == AppIconId.confirm ? 20 : 18,
        ),
      ),
      onPressed: onPressed,
    );
  }
}
