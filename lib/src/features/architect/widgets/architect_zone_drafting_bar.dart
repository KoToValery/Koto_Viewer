import 'package:flutter/material.dart';
import 'package:kotoview/src/core/icons/app_icon.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../bim_editing/properties/bim_distance_unit.dart';
import '../models/architect_zone.dart';
import '../models/architect_zone_presets.dart';
import '../services/architect_zone_tool.dart';
import 'architect_dialog.dart';
import 'architect_numeric_keypad.dart';
import 'architect_room_number_dialog.dart';
import 'architect_zone_preset_field.dart';

/// Unified top toolbar for Rooms and Apartments in the modern Material theme.
///
/// Supports two single-purpose modes:
/// - Drafting mode (`selectedZone == null`): drafts either a Room or an
///   Apartment without cross-purpose mixing.
/// - Selected-zone mode (`selectedZone != null`): loads the selected zone's
///   properties directly into the top bar for live inspection and editing.
class ArchitectZoneDraftingBar extends StatelessWidget {
  final ArchitectZoneKind kind;
  final ArchitectZoneTool tool;
  final ArchitectZonePresets zonePresets;
  final ArchitectZoneCategory category;
  final ValueChanged<ArchitectZoneCategory>? onCategoryChanged;
  final ArchitectZone? selectedZone;
  final List<ArchitectZone> allZones;
  final BimDistanceUnit units;
  final ValueChanged<ArchitectZone>? onZoneUpdated;
  final VoidCallback? onManageApartmentRooms;
  final VoidCallback? onEditContour;
  final VoidCallback? onOpenProperties;
  final VoidCallback onClose;
  final VoidCallback onUndo;
  final VoidCallback onCancel;
  final VoidCallback? onOpenScheduleTable;
  final VoidCallback? onPlaceTable;
  final VoidCallback? onOpenPresets;

  const ArchitectZoneDraftingBar({
    super.key,
    this.zonePresets = const ArchitectZonePresets(),
    required this.tool,
    this.kind = ArchitectZoneKind.room,
    required this.category,
    this.onCategoryChanged,
    this.selectedZone,
    this.allZones = const [],
    this.units = BimDistanceUnit.meters,
    this.onZoneUpdated,
    this.onManageApartmentRooms,
    this.onEditContour,
    this.onOpenProperties,
    required this.onClose,
    required this.onUndo,
    required this.onCancel,
    this.onOpenScheduleTable,
    this.onPlaceTable,
    this.onOpenPresets,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: tool,
      builder: (context, _) => _buildBar(context),
    );
  }

  Widget _buildBar(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final zone = selectedZone;
    final effectiveKind = zone?.kind ?? kind;
    final isApartment = effectiveKind == ArchitectZoneKind.apartment;
    final isSelfIntersecting =
        zone == null &&
        (tool.hasDraftCrossings ||
            tool.pointStatus == ZoneDraftingPointStatus.selfIntersects);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Material(
            key: const ValueKey('architect-zone-bar'),
            color: colors.surface,
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isSelfIntersecting
                    ? colors.error
                    : colors.outlineVariant,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: zone != null
                  ? (isApartment
                        ? _buildSelectedApartmentRow(context, l10n, colors, zone)
                        : _buildSelectedRoomRow(context, l10n, colors, zone))
                  : (isApartment
                        ? _buildApartmentDraftRow(context, l10n, colors, isSelfIntersecting)
                        : _buildRoomDraftRow(context, l10n, colors, isSelfIntersecting)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoomDraftRow(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
    bool isSelfIntersecting,
  ) {
    final isAuto = tool.placementMode == ArchitectZonePlacementMode.autoClick;
    final canClose = tool.canCloseDraft;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(AppIconId.zone, size: 18),
              const SizedBox(width: 6),
              SegmentedButton<ArchitectZonePlacementMode>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                  ),
                ),
                segments: [
                  ButtonSegment(
                    value: ArchitectZonePlacementMode.autoClick,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                    label: Text(l10n.architectZoneModeAuto),
                  ),
                  ButtonSegment(
                    value: ArchitectZonePlacementMode.manualPoints,
                    icon: const Icon(Icons.touch_app_outlined, size: 15),
                    label: Text(l10n.architectZoneModeManual),
                  ),
                ],
                selected: {tool.placementMode},
                onSelectionChanged: (sel) {
                  tool.placementMode = sel.first;
                },
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 150,
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<ArchitectZoneCategory>(
                    value: category,
                    isDense: true,
                    isExpanded: true,
                    dropdownColor: colors.surfaceContainerHigh,
                    style: TextStyle(color: colors.onSurface, fontSize: 13),
                    items: [
                      for (final cat in ArchitectZoneCategory.values)
                        DropdownMenuItem(
                          value: cat,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon.fromMaterial(
                                cat.icon,
                                size: 15,
                                color: cat.color,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  zonePresets.categoryName(cat, l10n),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.onSurface,
                                    fontWeight: cat == category
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (cat) {
                      if (cat != null) onCategoryChanged?.call(cat);
                    },
                  ),
                ),
              ),
              if (onOpenPresets != null)
                IconButton(
                  tooltip: l10n.architectZonePresetsTooltip,
                  icon: const AppIcon(AppIconId.settings, size: 19),
                  visualDensity: VisualDensity.compact,
                  onPressed: onOpenPresets,
                ),
              if (onOpenScheduleTable != null)
                IconButton(
                  tooltip: l10n.architectZoneScheduleTitle,
                  icon: const AppIcon(AppIconId.schedule, size: 19),
                  visualDensity: VisualDensity.compact,
                  onPressed: onOpenScheduleTable,
                ),
              if (onPlaceTable != null)
                IconButton(
                  tooltip: l10n.architectZoneTableActionPlace,
                  icon: Icon(
                    Icons.table_chart_outlined,
                    size: 19,
                    color: colors.primary,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: onPlaceTable,
                ),
              IconButton(
                tooltip: l10n.architectZoneCancelDraft,
                icon: const AppIcon(AppIconId.close, size: 19),
                visualDensity: VisualDensity.compact,
                onPressed: onCancel,
              ),
            ],
          ),
        ),
        if (!isAuto)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: _manualDraftActions(context, l10n, colors, canClose),
            ),
          ),
        if (isSelfIntersecting)
          _statusStrip(
            colors: colors,
            icon: Icons.warning_amber_rounded,
            text: l10n.architectZoneCrossingRepairHint,
            isError: true,
          )
        else if (isAuto)
          _statusStrip(
            colors: colors,
            icon: Icons.ads_click_rounded,
            text: l10n.architectZoneAutoPrompt,
          ),
      ],
    );
  }

  Widget _buildApartmentDraftRow(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
    bool isSelfIntersecting,
  ) {
    final canClose = tool.canCloseDraft;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(AppIconId.home, size: 18),
              const SizedBox(width: 6),
              Text(
                l10n.architectApartment,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              if (onOpenScheduleTable != null)
                IconButton(
                  tooltip: l10n.architectZoneScheduleTitle,
                  icon: const AppIcon(AppIconId.schedule, size: 19),
                  visualDensity: VisualDensity.compact,
                  onPressed: onOpenScheduleTable,
                ),
              if (onPlaceTable != null)
                IconButton(
                  tooltip: l10n.architectZoneTableActionPlace,
                  icon: Icon(
                    Icons.table_chart_outlined,
                    size: 19,
                    color: colors.primary,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: onPlaceTable,
                ),
              IconButton(
                tooltip: l10n.architectZoneCancelDraft,
                icon: const AppIcon(AppIconId.close, size: 19),
                visualDensity: VisualDensity.compact,
                onPressed: onCancel,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: _manualDraftActions(context, l10n, colors, canClose),
          ),
        ),
        if (isSelfIntersecting)
          _statusStrip(
            colors: colors,
            icon: Icons.warning_amber_rounded,
            text: l10n.architectZoneCrossingRepairHint,
            isError: true,
          )
        else if (!tool.isDrafting)
          _statusStrip(
            colors: colors,
            icon: Icons.info_outline_rounded,
            text: l10n.architectApartmentBoundaryHelp,
          ),
      ],
    );
  }

  List<Widget> _manualDraftActions(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
    bool canClose,
  ) => [
    _metricPill(
      colors: colors,
      icon: Icons.scatter_plot_outlined,
      label: '${tool.draftPointCount}',
    ),
    if (tool.activeSegmentLength != null) ...[
      const SizedBox(width: 4),
      _metricPill(
        colors: colors,
        icon: Icons.straighten_rounded,
        label:
            '${BimDistanceUnit.trimZeros(tool.activeSegmentLength!.toStringAsFixed(2))} m'
            '${tool.orthoLabel != null ? ' • ${tool.orthoLabel}' : ''}',
      ),
    ],
    if (tool.draftPointCount >= 2) ...[
      const SizedBox(width: 4),
      _metricPill(
        colors: colors,
        icon: Icons.crop_free_rounded,
        label: units.formatArea(tool.liveArea),
      ),
    ],
    IconButton(
      tooltip: l10n.architectZoneUndoPoint,
      icon: const AppIcon(AppIconId.undo, size: 18),
      visualDensity: VisualDensity.compact,
      onPressed: tool.draftPointCount > 0 ? onUndo : null,
    ),
    FilledButton.tonalIcon(
      key: const ValueKey('zone-draft-close'),
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
        minimumSize: const Size(0, 32),
      ),
      onPressed: canClose ? onClose : null,
      icon: const AppIcon(AppIconId.checkCircle, size: 16),
      label: Text(l10n.architectZoneClose),
    ),
  ];

  Widget _buildSelectedRoomRow(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
    ArchitectZone zone,
  ) {
    final updated = onZoneUpdated;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Tooltip(
          message: l10n.architectZoneNumber,
          child: InkWell(
            key: const ValueKey('zone-bar-number'),
            onTap: updated == null
                ? null
                : () async {
                    final number = await showArchitectRoomNumberDialog(
                      context,
                      zone.number,
                    );
                    if (context.mounted &&
                        number != null &&
                        number != zone.number) {
                      updated(zone.copyWith(number: number));
                    }
                  },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Text(
                '${l10n.architectZoneNumberPrompt} ${zone.number}',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 150,
          child: DropdownButtonHideUnderline(
            child: DropdownButton<ArchitectZoneCategory>(
              key: const ValueKey('zone-bar-category'),
              value: zone.category,
              isDense: true,
              isExpanded: true,
              dropdownColor: colors.surfaceContainerHigh,
              style: TextStyle(color: colors.onSurface, fontSize: 13),
              items: [
                for (final cat in ArchitectZoneCategory.values)
                  DropdownMenuItem(
                    value: cat,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon.fromMaterial(
                          cat.icon,
                          size: 15,
                          color: cat.color,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            zonePresets.categoryName(cat, l10n),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontWeight: cat == zone.category
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              onChanged: updated == null
                  ? null
                  : (newCat) {
                      if (newCat != null) {
                        updated(
                          zone.copyWith(
                            category: newCat,
                            name: zonePresets.categoryName(newCat, l10n),
                          ),
                        );
                      }
                    },
            ),
          ),
        ),
        ActionChip(
          key: const ValueKey('zone-bar-name'),
          visualDensity: VisualDensity.compact,
          avatar: const AppIcon(AppIconId.edit, size: 15),
          label: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(zone.name, overflow: TextOverflow.ellipsis),
          ),
          tooltip: l10n.architectZoneName,
          onPressed: updated == null
              ? null
              : () => _showQuickEditDialog(context, zone, updated),
        ),
        _metricPill(
          colors: colors,
          icon: Icons.crop_free_rounded,
          label: units.formatArea(zone.area),
        ),
        Tooltip(
          message: l10n.architectZoneManualHelp,
          child: FilterChip(
            key: const ValueKey('zone-manual-mode'),
            visualDensity: VisualDensity.compact,
            label: Text(l10n.architectZoneModeManual),
            selected: !zone.isAutoBoundary,
            onSelected: updated == null
                ? null
                : (manual) => updated(zone.copyWith(isAutoBoundary: !manual)),
          ),
        ),
        if (onOpenPresets != null)
          IconButton(
            tooltip: l10n.architectZonePresetsTooltip,
            icon: const AppIcon(AppIconId.settings, size: 19),
            visualDensity: VisualDensity.compact,
            onPressed: () => onOpenPresets!(),
          ),
        if (onOpenScheduleTable != null)
          IconButton(
            tooltip: l10n.architectZoneScheduleTitle,
            icon: const AppIcon(AppIconId.schedule, size: 19),
            visualDensity: VisualDensity.compact,
            onPressed: onOpenScheduleTable,
          ),
        if (onOpenProperties != null)
          IconButton(
            tooltip: l10n.architectProperties,
            icon: const AppIcon(AppIconId.properties, size: 19),
            visualDensity: VisualDensity.compact,
            onPressed: onOpenProperties,
          ),
        IconButton(
          tooltip: l10n.close,
          icon: const AppIcon(AppIconId.close, size: 19),
          visualDensity: VisualDensity.compact,
          onPressed: onClose,
        ),
      ],
    );
  }

  Widget _buildSelectedApartmentRow(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colors,
    ArchitectZone zone,
  ) {
    final updated = onZoneUpdated;
    final assignedRooms = allZones
        .where((z) => !z.isApartment && z.apartmentId == zone.id)
        .toList();
    final roomCount = assignedRooms.length;
    final netArea = assignedRooms.fold<double>(0.0, (sum, r) => sum + r.area);

    final title = '№ ${zone.number} · ${zone.name}';
    const radius = BorderRadius.all(Radius.circular(8));
    final outline = BorderSide(color: colors.outlineVariant);
    final fieldButton = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const RoundedRectangleBorder(borderRadius: radius),
      side: outline,
    );

    Widget field(String label, String value) => Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.fromBorderSide(outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
          ),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: title,
                child: OutlinedButton(
                  key: const ValueKey('zone-bar-name'),
                  style: fieldButton.copyWith(
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  onPressed: updated == null
                      ? null
                      : () => _showQuickEditDialog(context, zone, updated),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            if (onEditContour != null) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: l10n.architectApartmentEditContour,
                child: FilledButton.tonal(
                  key: const ValueKey('apartment-edit-contour'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: const RoundedRectangleBorder(borderRadius: radius),
                  ),
                  onPressed: onEditContour,
                  child: Text(l10n.architectZoneEditContour),
                ),
              ),
            ],
            if (onOpenScheduleTable != null)
              IconButton(
                tooltip: l10n.architectZoneScheduleTitle,
                icon: const AppIcon(AppIconId.schedule, size: 19),
                visualDensity: VisualDensity.compact,
                onPressed: onOpenScheduleTable,
              ),
            if (onOpenProperties != null)
              IconButton(
                tooltip: l10n.architectProperties,
                icon: const AppIcon(AppIconId.properties, size: 19),
                visualDensity: VisualDensity.compact,
                onPressed: onOpenProperties,
              ),
            IconButton(
              tooltip: l10n.close,
              icon: const AppIcon(AppIconId.close, size: 19),
              visualDensity: VisualDensity.compact,
              onPressed: onClose,
            ),
          ],
        ),
        const SizedBox(height: 6),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: field(l10n.architectApartmentNet, units.formatArea(netArea)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: field(l10n.architectApartmentGross, units.formatArea(zone.area)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Tooltip(
                  message: l10n.architectApartmentRoomsHelp,
                  child: Semantics(
                    button: true,
                    enabled: onManageApartmentRooms != null,
                    child: InkWell(
                      key: const ValueKey('apartment-rooms'),
                      borderRadius: radius,
                      onTap: onManageApartmentRooms,
                      child: field(l10n.architectApartmentRooms, '$roomCount'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricPill({
    required ColorScheme colors,
    required IconData icon,
    required String label,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: colors.outlineVariant),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colors.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  Widget _statusStrip({
    required ColorScheme colors,
    required IconData icon,
    required String text,
    bool isError = false,
  }) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isError
            ? colors.errorContainer.withValues(alpha: 0.45)
            : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isError ? colors.error : colors.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: isError ? colors.error : colors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isError ? colors.error : colors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: isError ? FontWeight.w600 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );

  void _showQuickEditDialog(
    BuildContext context,
    ArchitectZone zone,
    ValueChanged<ArchitectZone> onUpdated,
  ) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final numberController = TextEditingController(text: zone.number);
    final nameController = TextEditingController(text: zone.name);
    final floorController = TextEditingController(
      text: zone.floorFinish.isNotEmpty
          ? zone.floorFinish
          : zone.resolvedFloorFinish(l10n, zonePresets),
    );
    final wallController = TextEditingController(
      text: zone.wallFinish.isNotEmpty
          ? zone.wallFinish
          : zone.resolvedWallFinish(l10n, zonePresets),
    );
    final ceilingController = TextEditingController(
      text: zone.ceilingFinish.isNotEmpty
          ? zone.ceilingFinish
          : zone.resolvedCeilingFinish(l10n, zonePresets),
    );
    final heightController = TextEditingController(
      text: BimDistanceUnit.trimZeros(zone.clearHeight.toStringAsFixed(2)),
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => architectAlertDialog(
        backgroundColor: colors.surface,
        title: Row(
          children: [
            AppIcon(
              zone.isApartment ? AppIconId.home : AppIconId.zone,
              size: 20,
              color: colors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${zone.name} (${units.formatArea(zone.area)})',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 84,
                      child: TextField(
                        controller: numberController,
                        decoration: InputDecoration(
                          labelText: l10n.architectZoneNumberPrompt,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: zone.isApartment
                          ? TextField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: l10n.architectApartment,
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                            )
                          : ArchitectZonePresetField(
                              controller: nameController,
                              label: l10n.architectZoneName,
                              presets: [
                                for (final c in ArchitectZoneCategory.values)
                                  zonePresets.categoryName(c, l10n),
                              ],
                            ),
                    ),
                  ],
                ),
                if (!zone.isApartment) ...[
                  const SizedBox(height: 10),
                  ArchitectZonePresetField(
                    controller: floorController,
                    label: l10n.architectZoneFloorFinish,
                    presets: zonePresets.finishes('floor', l10n),
                  ),
                  const SizedBox(height: 10),
                  ArchitectZonePresetField(
                    controller: wallController,
                    label: l10n.architectZoneWallFinish,
                    presets: zonePresets.finishes('wall', l10n),
                  ),
                  const SizedBox(height: 10),
                  ArchitectZonePresetField(
                    controller: ceilingController,
                    label: l10n.architectZoneCeilingFinish,
                    presets: zonePresets.finishes('ceiling', l10n),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: heightController,
                  keyboardType: TextInputType.none,
                  onTap: () => openArchitectNumericKeypad(
                    context: ctx,
                    controller: heightController,
                    title: l10n.architectZoneClearHeight,
                    unitLabel: 'm',
                    decimals: 3,
                    min: .01,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.architectZoneClearHeight,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.architectZoneCancel),
          ),
          FilledButton(
            onPressed: () {
              final newH =
                  double.tryParse(heightController.text.replaceAll(',', '.')) ??
                  zone.clearHeight;
              onUpdated(
                zone.copyWith(
                  number: numberController.text.trim().isEmpty
                      ? zone.number
                      : numberController.text.trim(),
                  name: nameController.text.trim().isEmpty
                      ? zone.name
                      : nameController.text.trim(),
                  floorFinish: zone.isApartment ||
                          floorController.text.trim() ==
                              zone.resolvedFloorFinish(l10n, zonePresets)
                      ? zone.floorFinish
                      : floorController.text.trim(),
                  wallFinish: zone.isApartment ||
                          wallController.text.trim() ==
                              zone.resolvedWallFinish(l10n, zonePresets)
                      ? zone.wallFinish
                      : wallController.text.trim(),
                  ceilingFinish: zone.isApartment ||
                          ceilingController.text.trim() ==
                              zone.resolvedCeilingFinish(l10n, zonePresets)
                      ? zone.ceilingFinish
                      : ceilingController.text.trim(),
                  clearHeight: newH,
                ),
              );
              Navigator.pop(ctx);
            },
            child: Text(l10n.architectZoneSave),
          ),
        ],
      ),
    );
  }
}
