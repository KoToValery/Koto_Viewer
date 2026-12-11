import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_fenestration_style.dart';
import 'architect_draft_action_button.dart';
import 'architect_opening_dimensions.dart';
import 'fenestration_preview.dart';

Future<ArchitectFenestrationStyle?> showArchitectOpeningCasing(
  BuildContext context, {
  required ArchitectFenestrationStyle style,
  required bool enabled,
}) {
  var draft = style.copyWith(hasCasing: enabled);
  return showDialog<ArchitectFenestrationStyle>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (context, setState) {
        final l = context.l10n;
        void update(ArchitectFenestrationStyle next) =>
            setState(() => draft = next);

        Widget length(
          String label,
          double meters,
          double min,
          double max,
          ValueChanged<double> onChanged,
        ) => Row(
          children: [
            Expanded(child: Text(label)),
            architectNumericKeypadChip(
              context,
              label: label,
              unitLabel: 'cm',
              displayValue: meters * 100,
              min: min,
              max: max,
              onChanged: (cm) => onChanged(cm / 100),
            ),
          ],
        );

        return AlertDialog(
          key: const ValueKey('architect-opening-casing-dialog'),
          title: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l.architectOpeningCasingTitle),
            value: draft.hasCasing,
            onChanged: (value) => update(draft.copyWith(hasCasing: value)),
          ),
          scrollable: true,
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 128,
                  child: FenestrationPreview(style: draft),
                ),
                if (draft.hasCasing)
                  SizedBox(
                    width: double.infinity,
                    height: 70,
                    child: FenestrationPreview(
                      style: draft,
                      mode: FenestrationPreviewMode.plan,
                    ),
                  ),
                if (draft.hasCasing) ...[
                  length(
                    l.architectOpeningCasingWidth,
                    draft.casingWidth,
                    .5,
                    100,
                    (value) => update(draft.copyWith(casingWidth: value)),
                  ),
                  length(
                    l.architectOpeningCasingThickness,
                    draft.casingProjection,
                    .1,
                    50,
                    (value) => update(draft.copyWith(casingProjection: value)),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      FilterChip(
                        label: Text(l.architectOpeningCasingLeft),
                        selected: draft.includeLeftCasing,
                        onSelected: (value) =>
                            update(draft.copyWith(includeLeftCasing: value)),
                      ),
                      FilterChip(
                        label: Text(l.architectOpeningCasingRight),
                        selected: draft.includeRightCasing,
                        onSelected: (value) =>
                            update(draft.copyWith(includeRightCasing: value)),
                      ),
                      FilterChip(
                        label: Text(l.architectOpeningCasingBottom),
                        selected: draft.includeBottomCasing,
                        onSelected: (value) =>
                            update(draft.copyWith(includeBottomCasing: value)),
                      ),
                    ],
                  ),
                  if (draft.kind == FenestrationKind.window &&
                      (draft.includeLeftCasing || draft.includeRightCasing))
                    length(
                      l.architectOpeningCasingExtension,
                      draft.casingDepthBelowSill,
                      0,
                      300,
                      (value) =>
                          update(draft.copyWith(casingDepthBelowSill: value)),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            ArchitectDraftActionButton(
              buttonKey: const ValueKey('architect-opening-casing-cancel'),
              tooltip: l.cancel,
              onPressed: () => Navigator.pop(context),
            ),
            ArchitectDraftActionButton(
              buttonKey: const ValueKey('architect-opening-casing-apply'),
              confirm: true,
              tooltip: l.applyAction,
              onPressed: () => Navigator.pop(context, draft),
            ),
          ],
        );
      },
    ),
  );
}
