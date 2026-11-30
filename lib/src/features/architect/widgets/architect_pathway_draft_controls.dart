import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_landscape_models.dart';
import '../services/architect_landscape_tool.dart';

/// Compact selector for the pathway drafting / editing leading line
/// (`Axis`, `Left edge`, `Right edge`), matching `ArchitectWallReferenceControl`.
class ArchitectPathwayReferenceControl extends StatelessWidget {
  final PathwayReferenceLine value;
  final ValueChanged<PathwayReferenceLine> onChanged;
  final bool inline;

  const ArchitectPathwayReferenceControl({
    super.key,
    required this.value,
    required this.onChanged,
    this.inline = false,
  });

  static AppIconId iconFor(PathwayReferenceLine ref) => switch (ref) {
    PathwayReferenceLine.center => AppIconId.alignCenter,
    PathwayReferenceLine.left => AppIconId.alignLeft,
    PathwayReferenceLine.right => AppIconId.alignRight,
  };

  static String labelFor(AppLocalizations l, PathwayReferenceLine ref) =>
      ref.label(l);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (inline) {
      return Container(
        height: 30,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final ref in PathwayReferenceLine.values)
              Tooltip(
                message: labelFor(l, ref),
                child: InkWell(
                  key: ValueKey('pathway-ref-${ref.name}'),
                  onTap: () => onChanged(ref),
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    width: 30,
                    height: 28,
                    decoration: BoxDecoration(
                      color: value == ref
                          ? Colors.amberAccent.withValues(alpha: 0.22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Center(
                      child: AppIcon(
                        iconFor(ref),
                        size: 15,
                        color: value == ref
                            ? Colors.amberAccent
                            : Colors.white70,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Tooltip(
      message: l.architectWallLeadingLine,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<PathwayReferenceLine>(
            key: const ValueKey('pathway-draft-reference-dropdown'),
            value: value,
            isDense: true,
            dropdownColor: const Color(0xFF252D37),
            iconEnabledColor: Colors.white70,
            iconSize: 16,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            selectedItemBuilder: (_) => [
              for (final ref in PathwayReferenceLine.values)
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        iconFor(ref),
                        size: 14,
                        color: Colors.amberAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        labelFor(l, ref),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            items: [
              for (final ref in PathwayReferenceLine.values)
                DropdownMenuItem(
                  value: ref,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        iconFor(ref),
                        size: 14,
                        color: value == ref
                            ? Colors.amberAccent
                            : Colors.white70,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        labelFor(l, ref),
                        style: TextStyle(
                          color: value == ref
                              ? Colors.amberAccent
                              : Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            onChanged: (next) {
              if (next != null) onChanged(next);
            },
          ),
        ),
      ),
    );
  }
}

/// Compact inline drafting controls placed inside `ArchitectWallDraftingPanel.extraControls`
/// when drafting straight/curved/chained pathways.
class ArchitectPathwayDraftControls extends StatelessWidget {
  final PathwayReferenceLine referenceLine;
  final bool arcMode;
  final PathwayDraftCornerMode cornerMode;
  final double cornerChamferDistance;
  final double cornerFilletRadius;
  final ValueChanged<PathwayReferenceLine> onReferenceLineChanged;
  final VoidCallback onFlipSide;
  final ValueChanged<bool> onArcModeChanged;
  final ValueChanged<PathwayDraftCornerMode> onCornerModeChanged;
  final VoidCallback? onEditCornerDimension;

  const ArchitectPathwayDraftControls({
    super.key,
    required this.referenceLine,
    required this.arcMode,
    required this.cornerMode,
    required this.cornerChamferDistance,
    required this.cornerFilletRadius,
    required this.onReferenceLineChanged,
    required this.onFlipSide,
    required this.onArcModeChanged,
    required this.onCornerModeChanged,
    this.onEditCornerDimension,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ArchitectPathwayReferenceControl(
          value: referenceLine,
          onChanged: onReferenceLineChanged,
          inline: true,
        ),
        _toggleIcon(
          key: const ValueKey('pathway-draft-panel-flip'),
          tooltip: l.architectPathwayFlipTooltip,
          icon: AppIconId.flipHorizontal,
          active: false,
          onTap: onFlipSide,
        ),
        _toggleIcon(
          key: const ValueKey('pathway-draft-panel-arc'),
          tooltip: l.architectPathwayCurveSegment,
          icon: AppIconId.roundedCorner,
          active: arcMode,
          onTap: () => onArcModeChanged(!arcMode),
        ),
        _toggleIcon(
          key: const ValueKey('pathway-draft-panel-chamfer'),
          tooltip: l.architectChamfer,
          icon: AppIconId.chamfer,
          active: cornerMode == PathwayDraftCornerMode.chamfer,
          onTap: () => onCornerModeChanged(
            cornerMode == PathwayDraftCornerMode.chamfer
                ? PathwayDraftCornerMode.none
                : PathwayDraftCornerMode.chamfer,
          ),
        ),
        _toggleIcon(
          key: const ValueKey('pathway-draft-panel-fillet'),
          tooltip: l.architectFillet,
          icon: AppIconId.fillet,
          active: cornerMode == PathwayDraftCornerMode.fillet,
          onTap: () => onCornerModeChanged(
            cornerMode == PathwayDraftCornerMode.fillet
                ? PathwayDraftCornerMode.none
                : PathwayDraftCornerMode.fillet,
          ),
        ),
        if (cornerMode != PathwayDraftCornerMode.none &&
            onEditCornerDimension != null)
          InkWell(
            key: const ValueKey('pathway-draft-panel-corner-value'),
            onTap: onEditCornerDimension,
            borderRadius: BorderRadius.circular(7),
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.amberAccent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: Colors.amberAccent.withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                cornerMode == PathwayDraftCornerMode.chamfer
                    ? 'd=${cornerChamferDistance.toStringAsFixed(2)}'
                    : 'R=${cornerFilletRadius.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _toggleIcon({
    required Key key,
    required String tooltip,
    required AppIconId icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: active
                ? Colors.amberAccent.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? Colors.amberAccent : Colors.white24,
            ),
          ),
          child: Center(
            child: AppIcon(
              icon,
              size: 15,
              color: active ? Colors.amberAccent : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}
