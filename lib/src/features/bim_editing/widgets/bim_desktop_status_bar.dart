import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';

/// Live pointer coordinate and snap snapshot displayed in [BimDesktopStatusBar].
class BimStatusPointer {
  final Offset? coordMeters;
  final String? snapLabel;

  const BimStatusPointer({this.coordMeters, this.snapLabel});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BimStatusPointer &&
          coordMeters == other.coordMeters &&
          snapLabel == other.snapLabel;

  @override
  int get hashCode => Object.hash(coordMeters, snapLabel);
}

/// Compact desktop-grade bottom status bar showing live cursor coordinates,
/// active tool, snap/ortho/grid toggles, zoom level, storey, and inspector toggle.
class BimDesktopStatusBar extends StatelessWidget {
  final String activeToolLabel;
  final AppIconId? activeToolIcon;
  final ValueListenable<BimStatusPointer> pointerListenable;
  final String Function(Offset coordMeters)? formatCoordinates;
  final String? storeyLabel;
  final int selectedCount;
  final Listenable? zoomListenable;
  final String Function()? zoomLabelBuilder;
  final bool? snapEnabled;
  final VoidCallback? onToggleSnap;
  final bool? orthoEnabled;
  final VoidCallback? onToggleOrtho;
  final bool? gridEnabled;
  final VoidCallback? onToggleGrid;
  final bool? inspectorOpen;
  final VoidCallback? onToggleInspector;

  const BimDesktopStatusBar({
    super.key,
    required this.activeToolLabel,
    this.activeToolIcon,
    required this.pointerListenable,
    this.formatCoordinates,
    this.storeyLabel,
    this.selectedCount = 0,
    this.zoomListenable,
    this.zoomLabelBuilder,
    this.snapEnabled,
    this.onToggleSnap,
    this.orthoEnabled,
    this.onToggleOrtho,
    this.gridEnabled,
    this.onToggleGrid,
    this.inspectorOpen,
    this.onToggleInspector,
  });

  static String _defaultFormatCoordinates(Offset p) =>
      'X: ${p.dx.toStringAsFixed(2)} m  Y: ${p.dy.toStringAsFixed(2)} m';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      key: const ValueKey('desktop-status-bar'),
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF18181F),
        border: Border(
          top: BorderSide(color: Color(0xFF2C2C38), width: 1),
        ),
      ),
      child: Row(
        children: [
          if (activeToolIcon != null) ...[
            AppIcon(activeToolIcon!, size: 14, color: const Color(0xFF00E5FF)),
            const SizedBox(width: 6),
          ],
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(
                '${l.desktopInspectorActiveTool}: $activeToolLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const _StatusDivider(),
          Expanded(
            child: ValueListenableBuilder<BimStatusPointer>(
              valueListenable: pointerListenable,
              builder: (context, ptr, _) {
                final coord = ptr.coordMeters;
                final text = coord == null
                    ? 'X: —   Y: —'
                    : (formatCoordinates ?? _defaultFormatCoordinates)(coord);
                final snap = ptr.snapLabel;
                return Row(
                  children: [
                    Flexible(
                      child: Text(
                        text,
                        key: const ValueKey('desktop-status-coords'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (snap != null && snap.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x2600E5FF),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: const Color(0x6600E5FF),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          snap,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF00E5FF),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          if (selectedCount > 0) ...[
            const _StatusDivider(),
            Text(
              l.desktopStatusSelectedCount(selectedCount),
              key: const ValueKey('desktop-status-selection'),
              style: const TextStyle(
                color: Color(0xFF69F0AE),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (storeyLabel != null && storeyLabel!.isNotEmpty) ...[
            const _StatusDivider(),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(
                storeyLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                ),
              ),
            ),
          ],
          if (zoomListenable != null && zoomLabelBuilder != null) ...[
            const _StatusDivider(),
            AnimatedBuilder(
              animation: zoomListenable!,
              builder: (_, _) => Text(
                zoomLabelBuilder!(),
                key: const ValueKey('desktop-status-zoom'),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
          if (snapEnabled != null) ...[
            const _StatusDivider(),
            _StatusTogglePill(
              key: const ValueKey('desktop-status-snap'),
              label: '${l.desktopStatusSnapShort} (F3)',
              active: snapEnabled!,
              tooltip: snapEnabled!
                  ? l.snapEnabledTooltip
                  : l.snapDisabledTooltip,
              onPressed: onToggleSnap,
            ),
          ],
          if (orthoEnabled != null) ...[
            const SizedBox(width: 4),
            _StatusTogglePill(
              key: const ValueKey('desktop-status-ortho'),
              label: '${l.snapOrtho} (F8)',
              active: orthoEnabled!,
              tooltip: orthoEnabled!
                  ? l.orthoEnabledTooltip
                  : l.orthoDisabledTooltip,
              onPressed: onToggleOrtho,
            ),
          ],
          if (gridEnabled != null) ...[
            const SizedBox(width: 4),
            _StatusTogglePill(
              key: const ValueKey('desktop-status-grid'),
              label: l.architectDrawingGrid,
              active: gridEnabled!,
              tooltip: l.architectDrawingGrid,
              onPressed: onToggleGrid,
            ),
          ],
          if (inspectorOpen != null && onToggleInspector != null) ...[
            const SizedBox(width: 4),
            _StatusTogglePill(
              key: const ValueKey('desktop-status-inspector'),
              label: l.desktopInspectorTitle,
              active: inspectorOpen!,
              tooltip: l.desktopInspectorTooltip,
              onPressed: onToggleInspector,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusDivider extends StatelessWidget {
  const _StatusDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: const Color(0xFF2E2E3A),
    );
  }
}

class _StatusTogglePill extends StatelessWidget {
  final String label;
  final bool active;
  final String tooltip;
  final VoidCallback? onPressed;

  const _StatusTogglePill({
    super.key,
    required this.label,
    required this.active,
    required this.tooltip,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: active
                ? const Color(0x2800E5FF)
                : const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: active
                  ? const Color(0x8000E5FF)
                  : const Color(0x22FFFFFF),
              width: 0.8,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFF00E5FF) : Colors.white54,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
