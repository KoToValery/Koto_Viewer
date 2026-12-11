import 'dart:math' as math;
import '../services/architect_floor_drain_geometry.dart';
import 'package:kotoview/src/core/icons/app_icon.dart';
import 'dart:convert';
import '../models/architect_elements.dart';
import '../models/architect_line_style.dart';
import '../models/architect_hatch_pattern.dart';
import '../models/architect_drawing_color.dart';
import 'architect_drawing_color_picker.dart';
import 'architect_hatch_picker.dart';
import '../services/architect_hatch_patterns.dart';
import 'architect_line_style_picker.dart';
import 'architect_level_symbol_bar.dart';
import '../services/architect_line_styles.dart';
import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../models/architect_project.dart';
import '../rendering/architect_annotation_layout.dart';
import '../models/architect_wall.dart';
import '../models/architect_wall_type.dart';
import 'architect_wall_material_label.dart';
import '../models/architect_fenestration_style.dart';
import '../services/fenestration_library_service.dart';
import '../models/architect_door.dart';
import '../services/architect_plan_level.dart';
import '../services/architect_selection.dart';
import '../models/architect_zone.dart';
import 'dart:async';
import '../services/architect_properties_session.dart';
import '../services/architect_wall_compositions.dart';
import '../services/architect_wall_library.dart';
import 'architect_properties_shell.dart';
import 'architect_numeric_keypad.dart';
import 'architect_opening_casing_dialog.dart';
import 'architect_property_number_field.dart';
import 'architect_properties_plan_preview.dart';
import 'architect_room_number_dialog.dart';
import 'architect_wall_composition_editor.dart';
import 'architect_wall_type_label.dart';
import 'architect_wall_type_picker.dart';
import 'architect_component_library_dialog.dart';
import '../models/architect_surface_texture.dart';
import 'architect_texture_choices.dart';

// ============================================================================
// MASTER ARCHITECT ELEMENT PROPERTIES DIALOG LLM SEARCH INDEX & TABLE OF CONTENTS
// ============================================================================
// COMPANION MAP: See 'architect_element_properties_dialog.index.md' for reference patterns and symbols.
// QUICK NAV: Use rg -n on a [TAG:...] anchor or concrete class/method name from the companion map.
//
// [SEC-01-WIDGET]  [TAG:ARCH_PROPS_WIDGET] Declarations: `ArchitectElementPropertiesDialog`
// [SEC-02-STATE]   [TAG:ARCH_PROPS_STATE] `_ArchitectElementPropertiesDialogState` state fields (45 fields: `v
// [SEC-03-LIFECYCL] [TAG:ARCH_PROPS_STATE_LIFECYCLE] Lifecycle & Initialization: `initState`, `label`, `reference`, `metr
// [SEC-04-ZONES]   [TAG:ARCH_PROPS_ZONE_ROOMS] Zones, Rooms & Area Schedules: `_zoneNumberAndNameFields`, `_zoneMet
// [SEC-05-ZONES]   [TAG:ARCH_PROPS_ZONE_FINISH] Zones, Rooms & Area Schedules: `_zoneFinishField`, `numberField`, `m
// [SEC-06-CORE]    [TAG:ARCH_PROPS_CORE_LOGIC] Core Operations & Helpers: `_candidate`, `_save`, `_textField`, `_wa
// [SEC-07-CORE]    [TAG:ARCH_PROPS_TEXT_FIELDS] Core Operations & Helpers: `_textFields`, `_levelFields`, `_title` (
// [SEC-08-BUILD]   [TAG:ARCH_PROPS_BUILD_LAYOUT] Widget Build & HUD Layout: `build` (1 methods)
// ============================================================================

// === SECTION: [SEC-01-WIDGET] WIDGET DECLARATIONS & PUBLIC API ===
// --- SUBSECTION: [TAG:ARCH_PROPS_WIDGET] Declarations: `ArchitectElementPropertiesDialog` ---
class ArchitectElementPropertiesDialog extends StatefulWidget {
  final bool Function(ArchitectProject)? onApplyProject;
  final void Function(ArchitectProject?)? onPreview;
  final String? viewKey;
  final int? drawingScale;
  final ArchitectProject Function(ArchitectProject)? prepare;
  final bool Function()? isCurrent;
  final ArchitectProject project;
  final Set<String> elementIds;
  final VoidCallback? onSlabLayers;
  final VoidCallback? onScheduleTable;
  final void Function(Map<String, double>, Map<String, String>)? onWallLayers,
      onWallPlinth;
  final bool Function(Map<String, double>, Map<String, String>)? onStraighten;
  final bool Function(Map<String, double>, Map<String, String>) onApply;
  const ArchitectElementPropertiesDialog({
    super.key,
    required this.project,
    required this.elementIds,
    required this.onApply,
    this.onApplyProject,
    this.onPreview,
    this.prepare,
    this.viewKey,
    this.drawingScale,
    this.isCurrent,
    this.onSlabLayers,
    this.onScheduleTable,
    this.onWallLayers,
    this.onWallPlinth,
    this.onStraighten,
  });
  @override
  State<ArchitectElementPropertiesDialog> createState() =>
      _ArchitectElementPropertiesDialogState();
}

// === SECTION: [SEC-02-STATE] ARCHITECTELEMENTPROPERTIESDIALOGSTATE STATE & FIELDS ===
// --- SUBSECTION: [TAG:ARCH_PROPS_STATE] `_ArchitectElementPropertiesDialogState` state fields (45 fields: `values`, `texts`, `panelPlacement`, `_lineStyle`, `_hatchPattern`) ---
class _ArchitectElementPropertiesDialogState
    extends State<ArchitectElementPropertiesDialog> {
  final values = <String, double>{};
  final texts = <String, String>{};
  Map<String, dynamic> get panelPlacement => Map<String, dynamic>.from(
    texts.containsKey('wallPanelPlacement')
        ? jsonDecode(texts['wallPanelPlacement']!) as Map
        : records.first['systemPlacement'] as Map? ?? {},
  );
  // === SECTION: [SEC-03-LIFECYCL] LIFECYCLE & INITIALIZATION ===
  // --- SUBSECTION: [TAG:ARCH_PROPS_STATE_LIFECYCLE] Lifecycle & Initialization: `initState`, `label`, `reference`, `metric` (5 methods) ---
  void updatePanelPlacement(Map<String, dynamic> patch) => setState(() {
    texts['wallPanelPlacement'] = jsonEncode({...panelPlacement, ...patch});
  });
  ArchitectLineStyle? _lineStyle;
  ArchitectHatchPattern? _hatchPattern;
  ArchitectDrawingColor? _hatchColor;
  bool? _hatchBorder;
  bool? _maskBorder;
  bool _preserveDimensionsOnStyleChange = true;
  bool _preserveWallPosition = true;
  bool get _supportsHatch => widget.elementIds.every(
    (id) => widget.project.activeStorey.cadPrimitives.any(
      (p) => p.id == id && p.type == CadPrimitiveType.hatch,
    ),
  );
  bool get _supportsMask => widget.elementIds.isNotEmpty &&
      widget.elementIds.every(
        (id) => widget.project.activeStorey.cadPrimitives.any(
          (p) => p.id == id && p.type == CadPrimitiveType.mask,
        ),
      );
  bool get _areWalls => widget.elementIds.every(
    (id) => widget.project.activeStorey.walls.any((w) => w.id == id),
  );
  bool get _areGridAxes =>
      widget.elementIds.isNotEmpty &&
      widget.elementIds.every(
        (id) => widget.project.gridAxes.any((a) => a.id == id),
      );
  bool get _supportsLineStyle => widget.elementIds.every(
    (id) => widget.project.activeStorey.cadPrimitives.any(
      (p) => p.id == id && p.type != CadPrimitiveType.circle,
    ),
  );
  late final Map<String, double?> fields;
  late final bool _calculatedPlanLevel;
  late final List<Map<String, dynamic>> records;
  String reference(Map<String, dynamic> record) =>
      switch (record['referenceLine']) {
        'left' => record['exteriorSide'] == 'right' ? 'inner' : 'outer',
        'right' => record['exteriorSide'] == 'right' ? 'outer' : 'inner',
        final String value => value,
        _ => 'center',
      };
  @override
  void initState() {
    super.initState();
    records = [
      for (final id in widget.elementIds)
        ArchitectSelection.record(widget.project, id),
    ];
    if (_supportsHatch) {
      final hatches = widget.project.activeStorey.cadPrimitives
          .where((p) => widget.elementIds.contains(p.id))
          .toList();
      final patterns = hatches.map((p) => p.hatchPattern).toSet();
      if (patterns.length == 1) _hatchPattern = patterns.single;
      final colors = hatches.map((p) => p.drawingColor).toSet();
      if (colors.length == 1) _hatchColor = colors.single;
      final borders = hatches.map((p) => p.hatchBorder).toSet();
      if (borders.length == 1) _hatchBorder = borders.single;
    }
    if (_supportsMask) {
      final borders = widget.project.activeStorey.cadPrimitives
          .where((p) => widget.elementIds.contains(p.id))
          .map((p) => p.maskBorder ?? false)
          .toSet();
      if (borders.length == 1) _maskBorder = borders.single;
    }
    if (_supportsLineStyle) {
      final styles = widget.project.activeStorey.cadPrimitives
          .where((p) => widget.elementIds.contains(p.id))
          .map((p) => p.lineStyle)
          .toSet();
      if (styles.length == 1) _lineStyle = styles.single;
    }
    if (_areWalls &&
        records.map(reference).toSet().length == 1 &&
        records.any(
          (e) => e['referenceLine'] == 'left' || e['referenceLine'] == 'right',
        )) {
      texts['referenceLine'] = reference(records.first);
    }
    final all = [
      for (final id in widget.elementIds)
        ArchitectSelection.fields(widget.project, id),
    ];
    fields = {
      for (final entry in all.first.entries)
        if (all.every((f) => f.containsKey(entry.key)))
          entry.key: all.every((f) => f[entry.key] == entry.value)
              ? entry.value
              : null,
    };
    final isDoor =
        records.isNotEmpty &&
        records.every(
          (e) => e.containsKey('offsetRatio') && e.containsKey('isHingeLeft'),
        );
    final isWindow =
        records.isNotEmpty &&
        records.every(
          (e) => e.containsKey('offsetRatio') && e.containsKey('panesCount'),
        );
    if (isDoor || isWindow) {
      final styleIds = records.map((e) => e['styleId'] as String?).toSet();
      if (styleIds.length == 1 && styleIds.first != null) {
        texts['styleId'] = styleIds.first!;
      }
      final casings = records.map((e) => e['hasCasing'] as bool?).toSet();
      if (casings.length == 1 && casings.first != null) {
        texts['hasCasing'] = '${casings.first}';
      }
    }
    if (isWindow) {
      final flips = records
          .map((e) => e['isFlipped'] as bool? ?? false)
          .toSet();
      if (flips.length == 1) {
        texts['isFlipped'] = '${flips.first}';
      }
    }
    final isZone =
        records.isNotEmpty &&
        records.every(
          (e) => e.containsKey('category') && e.containsKey('floorFinish'),
        );
    if (isZone) {
      final categories = records.map((e) => e['category'] as String?).toSet();
      if (categories.length == 1 && categories.first != null) {
        texts['category'] = categories.first!;
      }
      final numbers = records.map((e) => e['number'] as String?).toSet();
      if (numbers.length == 1 && numbers.first != null) {
        texts['number'] = numbers.first!;
      }
      final names = records.map((e) => e['name'] as String?).toSet();
      if (names.length == 1 && names.first != null) {
        texts['name'] = names.first!;
      }
      final floorFinishes = records
          .map((e) => e['floorFinish'] as String?)
          .toSet();
      if (floorFinishes.length == 1 && floorFinishes.first != null) {
        texts['floorFinish'] = floorFinishes.first!;
      }
      final wallFinishes = records
          .map((e) => e['wallFinish'] as String?)
          .toSet();
      if (wallFinishes.length == 1 && wallFinishes.first != null) {
        texts['wallFinish'] = wallFinishes.first!;
      }
      final ceilingFinishes = records
          .map((e) => e['ceilingFinish'] as String?)
          .toSet();
      if (ceilingFinishes.length == 1 && ceilingFinishes.first != null) {
        texts['ceilingFinish'] = ceilingFinishes.first!;
      }
      final autoBoundaries = records
          .map((e) => e['isAutoBoundary'] as bool?)
          .toSet();
      if (autoBoundaries.length == 1 && autoBoundaries.first != null) {
        texts['isAutoBoundary'] = '${autoBoundaries.first!}';
      }
    }
    if (_isText) fields.remove('fontSize');
    final storey = widget.project.activeStorey;
    _calculatedPlanLevel = _isLevel &&
        ArchitectPlanLevel.isFloorPlan(storey, widget.viewKey) &&
        records.every((record) => record['leaderAnchor'] == null);
    if (_calculatedPlanLevel) {
      final elevations = {
        for (final marker in storey.elevationMarkers)
          if (widget.elementIds.contains(marker.id))
            ArchitectPlanLevel.elevationAt(widget.project, marker.position),
      };
      fields['elevation'] = elevations.length == 1 ? elevations.single : null;
    }
    if (_isLevel) {
      for (final key in ['levelUnits', 'levelDecimals']) {
        if (records.every((e) => e[key] == null)) texts[key] = 'inherit';
      }
    }
    _initialTexts = Map.of(texts);
    if (records.every((e) => e.containsKey('floorFinish'))) {
      fields['targetArea'] =
          (records.map((e) => e['targetArea']).toSet().length == 1
                  ? records.first['targetArea'] as num?
                  : null)
              ?.toDouble();
    }
  }

  String label(String key) {
    final l = context.l10n;
    return switch (key) {
      'arcRadius' => l.propertiesRadius,
      'height' => isSlopedWall
          ? l.architectPropertyStartHeight
          : l.architectPropertyHeight,
      'endHeight' => l.architectPropertyEndHeight,
      'tiltAngle' => l.architectPropertyTiltAngle,
      'width' =>
        widget.elementIds.every(
              (id) => widget.project.activeStorey.columns.any(
                (c) => c.id == id && c.shape.name == 'circular',
              ),
            )
            ? l.propertiesDiameter
            : l.architectPropertyWidth,
      'depth' => l.architectPropertyDepth,
      'thickness' =>
        _areWalls
            ? l.architectPropertyTotal
            : l.architectPropertyThickness,
      'strokeWidth' => l.architectStrokeWeight,
      'coreThickness' => l.architectWallCoreThickness,
      'insulationThicknessOverride' => l.architectPropertyThickness,
      'rotationDeg' || 'angle' => l.architectPropertyAngle,
      'slopeDegrees' || 'slopePercent' => l.propertiesSlope,
      'hatchAngle' => l.architectPropertyAngle,
      'hatchScale' => l.architectHatchScale,
      'stepCount' => l.architectPropertySteps,
      'sillHeight' => l.architectPropertySill,
      'elevation' => l.architectToolLevel,
      'offsetDistance' => l.architectPropertyOffset,
      'baseOffset' => l.propertiesBaseOffset,
      'clearHeight' => l.architectZoneClearHeight,
      'targetArea' => l.architectZoneTargetArea,
      'fontSize' => l.propertiesTextHeight,
      'arrowLength' => l.architectWallLength,
      _ => l.architectPropertySize,
    };
  }

  // Legacy stroke weights are shown as paper mm, independently of model units.
  bool metric(String key) => !{
    'strokeWidth',
    'rotationDeg',
    'stepCount',
    'hatchScale',
    'hatchAngle',
    'slopeDegrees',
  }.contains(key);
  bool get isSlopedWall =>
      (values.containsKey('endHeight') ||
          (_common('endHeight') != null && !_cleared.contains('endHeight'))) &&
      _areWalls;

  // === SECTION: [SEC-04-ZONES] ZONES, ROOMS & AREA SCHEDULES ===
  // --- SUBSECTION: [TAG:ARCH_PROPS_ZONE_ROOMS] Zones, Rooms & Area Schedules: `_zoneNumberAndNameFields`, `_zoneMetricsBanner`, `_zoneCategoryField`, `fieldValue` (4 methods) ---
  double? fieldValue(String key) {
    if (_cleared.contains(key)) return null;
    if (key == 'height' &&
        _areWalls &&
        followsHeight &&
        normalWalls &&
        !isSlopedWall) {
      return widget.project.activeStorey.height;
    }
    if (key == 'thickness' &&
        fields.containsKey('coreThickness') &&
        (values.containsKey('coreThickness') ||
            values.containsKey('insulationThicknessOverride'))) {
      final core = values['coreThickness'] ?? fields['coreThickness'];
      final insulation =
          values['insulationThicknessOverride'] ??
          fields['insulationThicknessOverride'];
      return core != null && insulation != null ? core + insulation : null;
    }
    return values[key] ?? fields[key];
  }

  bool get followsHeight =>
      texts['followStoreyHeight'] == 'true' ||
      (!texts.containsKey('followStoreyHeight') &&
          records.every((e) => e['followStoreyHeight'] == true));
  bool get normalWalls =>
      _areWalls && records.every((e) => !ArchitectWall.fromJson(e).isParapet);
  Widget _zoneMetricsBanner(
    ArchitectZone zone,
    AppLocalizations l,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: zone.color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: zone.color.withValues(alpha: 0.3)),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.square_foot, size: 16, color: zone.color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '${l.architectZoneAreaLabel}: ${widget.project.units.formatArea(zone.area)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        Text(
          '${l.architectZonePerimeterLabel}: ${widget.project.formatLength(zone.perimeter)}',
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  Widget _zoneCategoryField(AppLocalizations l) {
    return DropdownButtonFormField<String>(
      key: ValueKey(
        'architect-property-category-${texts['category'] ?? _common('category')}',
      ),
      isExpanded: true,
      decoration: InputDecoration(
        labelText: l.architectZoneCategory,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      initialValue: texts['category'] ?? _common('category') as String?,
      items: [
        for (final cat in ArchitectZoneCategory.values)
          DropdownMenuItem(
            value: cat.name,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon.fromMaterial(cat.icon, size: 18, color: cat.color),
                const SizedBox(width: 8),
                Text(cat.localizedName(l)),
              ],
            ),
          ),
      ],
      onChanged: (val) {
        if (val != null) {
          setState(() {
            texts['category'] = val;
            final newCat = ArchitectZoneCategory.values.firstWhere(
              (c) => c.name == val,
              orElse: () => ArchitectZoneCategory.custom,
            );
            final currentName =
                texts['name'] ?? (records.first['name'] as String? ?? '');
            if (currentName.isEmpty ||
                ArchitectZoneCategory.values.any(
                  (c) => c.localizedName(l) == currentName,
                )) {
              texts['name'] = newCat.localizedName(l);
            }
          });
        }
      },
    );
  }

  Widget _zoneNumberAndNameFields(AppLocalizations l) {
    final isApartment = records.every(
      (record) => record['kind'] == ArchitectZoneKind.apartment.name,
    );
    final currentNumber =
        texts['number'] ??
        (records.map((e) => e['number']).toSet().length == 1
            ? records.first['number'] as String? ?? '1'
            : '');
    final currentName =
        texts['name'] ??
        (records.map((e) => e['name']).toSet().length == 1
            ? records.first['name'] as String? ?? ''
            : '');
    final numberController = _textControllers.putIfAbsent(
      'number',
      () => TextEditingController(text: currentNumber),
    );
    final nameController = _textControllers.putIfAbsent(
      'name',
      () => TextEditingController(text: currentName),
    );
    void updateNumber(String value) {
      texts['number'] = value;
      _inputDirty = true;
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 300), () {
        if (mounted) _preview();
      });
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 75,
          child: TextFormField(
            key: ValueKey(
              'architect-property-number-${_initialText("number")}',
            ),
            controller: numberController,
            readOnly: !isApartment,
            enableInteractiveSelection: isApartment,
            onTap: isApartment
                ? null
                : () async {
                    final number = await showArchitectRoomNumberDialog(
                      context,
                      numberController.text,
                    );
                    if (!mounted ||
                        number == null ||
                        number == numberController.text) {
                      return;
                    }
                    numberController.text = number;
                    updateNumber(number);
                  },
            decoration: InputDecoration(
              labelText: l.architectZoneNumberPrompt,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
            onChanged: isApartment ? updateNumber : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            key: ValueKey('architect-property-name-${_initialText("name")}'),
            controller: nameController,
            decoration: InputDecoration(
              labelText: l.architectZoneName,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
            ),
            onChanged: (v) {
              texts['name'] = v;
              _inputDirty = true;
              _timer?.cancel();
              _timer = Timer(const Duration(milliseconds: 300), () {
                if (mounted) _preview();
              });
            },
          ),
        ),
      ],
    );
  }

  // === SECTION: [SEC-05-ZONES] ZONES, ROOMS & AREA SCHEDULES ===
  // --- SUBSECTION: [TAG:ARCH_PROPS_ZONE_FINISH] Zones, Rooms & Area Schedules: `_zoneFinishField`, `numberField`, `materialField`, `_zoneBoundaryModeSwitch` (7 methods) ---
  Widget _zoneFinishField(String key, String label, List<String> presets) {
    final current =
        texts[key] ??
        (records.map((e) => e[key]).toSet().length == 1
            ? records.first[key] as String? ?? ''
            : '');
    final controller = _textControllers.putIfAbsent(
      key,
      () => TextEditingController(text: current),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              key: ValueKey('architect-property-$key-${_initialText(key)}'),
              controller: controller,
              decoration: InputDecoration(
                labelText: label,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              onChanged: (v) {
                texts[key] = v;
                _inputDirty = true;
                _timer?.cancel();
                _timer = Timer(const Duration(milliseconds: 300), () {
                  if (mounted) _preview();
                });
              },
            ),
          ),
          PopupMenuButton<String>(
            tooltip: label,
            icon: const AppIcon(AppIconId.expandMore, size: 22),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onSelected: (val) {
              controller.text = val;
              texts[key] = val;
              _inputDirty = true;
              setState(() {});
              _preview();
            },
            itemBuilder: (_) => [
              for (final preset in presets.toSet())
                PopupMenuItem(value: preset, child: Text(preset)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _zoneBoundaryModeSwitch(AppLocalizations l) {
    final isAuto = texts['isAutoBoundary'] == 'false'
        ? false
        : (texts['isAutoBoundary'] == 'true'
              ? true
              : (_common('isAutoBoundary') as bool?));
    return CheckboxListTile(
      key: const ValueKey('architect-property-isAutoBoundary'),
      tristate: true,
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(l.architectZoneBoundaryAuto),
      subtitle: Text(
        l.architectZoneBoundaryAutoDesc,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
      ),
      value: isAuto,
      onChanged: (val) {
        if (val != null) {
          setState(() => texts['isAutoBoundary'] = '$val');
        }
      },
    );
  }

  Widget numberField(String key, bool walls) => ArchitectPropertyNumberField(
    key: ValueKey('architect-property-$key'),
    descriptor: ArchitectPropertyDescriptor.of(key),
    project: key == 'elevation' && _isLevel
        ? widget.project.copyWith(
            units: _levelUnit,
            distanceDecimals: _levelDigits,
          )
        : widget.project,
    label: label(key),
    value: fieldValue(key),
    onClear: (key == 'targetArea' || key == 'tiltAngle')
        ? () => setState(() {
            values.remove(key);
            _cleared.add(key);
            fields[key] = null;
          })
        : null,
    readOnly:
        (key == 'elevation' && _calculatedPlanLevel) ||
        (walls && (key == 'thickness' || (key == 'height' && followsHeight))),
    showReadOnlyIcon: !walls || key != 'height',
    helper: walls && key == 'thickness'
        ? context.l10n.propertiesCalculated
        : walls && key == 'height' && followsHeight
        ? context.l10n.architectWallFollowStorey
        : null,
    onChanged: (value) => setState(() {
      if (value == fields[key]) {
        values.remove(key);
      } else {
        _cleared.remove(key);
        values[key] = value;
      }
    }),
  );

  Widget materialField(String key) {
    final l = context.l10n;
    final core = key == 'coreMaterial';
    final options = core
        ? WallCoreMaterial.values.map((m) => (m.name, m.label(l)))
        : WallInsulationMaterial.values.map((m) => (m.name, m.label(l)));
    final names = records.map((e) => e[key]).toSet();
    return DropdownButtonFormField<String>(
      key: ValueKey('architect-property-$key-${_initialText(key)}'),
      isExpanded: true,
      initialValue:
          texts[key] ?? (names.length == 1 ? names.first as String? : null),
      decoration: InputDecoration(
        labelText: core
            ? l.architectPropertyCore
            : l.architectPropertyInsulation,
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(value: option.$1, child: Text(option.$2)),
      ],
      onChanged: (value) {
        if (value != null) setState(() => texts[key] = value);
      },
    );
  }

  final _form = GlobalKey<FormState>();
  final _shell = GlobalKey<ArchitectPropertiesShellState>();
  final _compositionHandle = ArchitectPropertiesEditorHandle();
  late final Map<String, String> _initialTexts;
  String _initialText(String key) => _initialTexts[key] ?? (_common(key)?.toString() ?? "");
  Timer? _timer;
  int _tab = 0;
  ArchitectSurfaceTexture? _exteriorTexture, _interiorTexture;
  int _typeVersion = 0;
  String? _error;
  ArchitectWallType? _composition;
  ArchitectWallPlinthPatch? _region;
  bool _compositionChanged = false;
  bool _flipMixed = false;
  late final _session = ArchitectPropertiesSession(widget.project);
  late ArchitectProject _draft = widget.project;
  final _cleared = <String>{};
  final _textControllers = <String, TextEditingController>{};
    Object? _common(String key) {
    final all = records.map((e) => e[key]).toSet();
    return all.length == 1 ? all.single : null;
  }

  void _setDoorOrientation(String key, bool val) {
    setState(() {
      texts[key] = '$val';
      final effectiveLeft = texts.containsKey('isHingeLeft')
          ? texts['isHingeLeft'] == 'true'
          : _common('isHingeLeft') as bool?;
      final effectiveInward = texts.containsKey('openInward')
          ? texts['openInward'] == 'true'
          : _common('openInward') as bool?;
      if (effectiveLeft == null || effectiveInward == null) return;
      final currentSpec = texts['specId'] ?? (_common('specId') as String?);
      final updated = ArchitectDoor.updateSpecIdHanding(
        specId: currentSpec,
        isHingeLeft: effectiveLeft,
        openInward: effectiveInward,
      );
      if (updated != null && updated != currentSpec) {
        texts['specId'] = updated;
        final controller = _textControllers['specId'];
        if (controller != null && controller.text != updated) {
          controller.text = updated;
        }
      }
    });
  }

  Map<String, String> get _patch => {
    if (!_preserveWallPosition && texts.containsKey('referenceLine'))
      'preserveWallPosition': 'false',
    for (final e in texts.entries)
      if (e.value != (_initialTexts[e.key] ?? '${_common(e.key) ?? ''}'))
        e.key: e.value,
  };
  bool _inputDirty = false;
  bool get _dirty =>
      _flipMixed ||
      _exteriorTexture != null ||
      _interiorTexture != null ||
      (_compositionHandle.isDirty?.call() ?? false) ||
      _inputDirty ||
      _paperTextMm != null ||
      _resetTextSize ||
      _projectLevelUnits != null ||
      _projectLevelDecimals != null ||
      _cleared.isNotEmpty ||
      values.isNotEmpty ||
      _patch.isNotEmpty ||
      _composition != null;
  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) _preview();
    });
  }

  // === SECTION: [SEC-06-CORE] CORE OPERATIONS & HELPERS ===
  // --- SUBSECTION: [TAG:ARCH_PROPS_CORE_LOGIC] Core Operations & Helpers: `_candidate`, `_save`, `_textField`, `_wallType` (9 methods) ---
  ArchitectProject _candidate() {
    final patch = _patch;
    var next = values.isEmpty && _cleared.isEmpty && patch.isEmpty
        ? widget.project
        : SetArchitectElementProperties(
            storeyId: widget.project.activeStoreyId,
            elementIds: widget.elementIds,
            values: values,
            clearValues: _cleared,
            textValues: patch,
            preserveWallPosition: _preserveWallPosition,
          ).apply(widget.project);
    if (_exteriorTexture != null || _interiorTexture != null) {
      final storey = next.activeStorey;
      next = next.updateActiveStorey(
        storey.copyWith(walls: [
          for (final wall in storey.walls)
            if (widget.elementIds.contains(wall.id))
              wall.copyWith(
                exteriorTexture: _exteriorTexture,
                interiorTexture: _interiorTexture,
              )
            else
              wall,
        ]),
      );
    }
    if (_composition != null) {
      final originalWall = widget.project.activeStorey.walls.firstWhere(
        (wall) => widget.elementIds.contains(wall.id),
      );
      final compositionHeight = _composition!.customHeight;
      final heightEdited = _composition!.railing != null &&
          compositionHeight != null &&
          (compositionHeight - originalWall.height).abs() > 1e-9;
      next = SetArchitectWallComposition(
        type: _composition!,
        storeyId: widget.project.activeStoreyId,
        wallIds: widget.elementIds,
        plinthPatch: _region,
        preserveComposition: !_compositionChanged,
        railingHeight: heightEdited ? compositionHeight : null,
      ).apply(next);
      if (_composition!.isCatalogType && !_composition!.isFactoryPreset) {
        unawaited(ArchitectWallLibrary.saveCustomType(_composition!));
      }
    }
    if (_flipMixed) {
      for (final wall in widget.project.activeStorey.walls.where(
        (w) => widget.elementIds.contains(w.id),
      )) {
        next = SetArchitectElementProperties(
          storeyId: widget.project.activeStoreyId,
          elementIds: {wall.id},
          textValues: {
            'exteriorSideMode': 'manual',
            'exteriorSide': wall.exteriorSide == WallExteriorSide.right
                ? 'left'
                : 'right',
          },
        ).apply(next);
      }
    }
    if (_paperTextMm != null || _resetTextSize) {
      final sizes = Map<String, double>.of(next.document.commonOverrideMm);
      for (final id in widget.elementIds) {
        final role = _annotationRole(id);
        final key = '$_viewKey/$id/${role.name}';
        if (_resetTextSize) {
          sizes.remove(key);
          if (role == ArchitectAnnotationRole.leaderNote) {
            sizes.remove('$_viewKey/$id/ordinary');
          }
        } else {
          sizes[key] = ArchitectDrawingScale(_scale).textAtReferenceScale(
            _paperTextMm!,
          );
        }
      }
      next = next.copyWith(document: next.document.copyWith(overrideMm: sizes));
    }
    next = next.copyWith(
      levelUnits: _projectLevelUnits,
      levelDecimals: _projectLevelDecimals,
    );
    return widget.prepare?.call(next) ?? next;
  }

  bool _preview({bool notify = true}) {
    try {
      if (widget.isCurrent?.call() == false) throw StateError('stale');
      _session.stage('properties', (_) => _candidate());
      _draft = _session.preview;
      if (notify) widget.onPreview?.call(_draft);
      super.setState(() => _error = null);
      return true;
    } on ArchitectRailingOpeningsError {
      super.setState(() => _error = context.l10n.railingHasOpenings);
      return false;
    } on ArgumentError {
      super.setState(() => _error = context.l10n.propertiesInvalid);
      return false;
    } on StateError {
      super.setState(() => _error = context.l10n.propertiesStale);
      return false;
    }
  }

  void _save() {
    _timer?.cancel();
    if (!_dirty) {
      Navigator.pop(context);
      return;
    }
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      _shell.currentState?.expand();
      setState(() => _error = context.l10n.propertiesInvalid);
      final field = invalid.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (field.mounted) Scrollable.ensureVisible(field.context);
      });
      return;
    }
    if (_compositionHandle.validate != null &&
        !_compositionHandle.validate!()) {
      setState(() {
        _tab = 1;
        _error = context.l10n.propertiesInvalid;
      });
      _shell.currentState?.expand();
      return;
    }
    if (!_preview(notify: false)) return;
    if (!_dirty ||
        (widget.onApplyProject?.call(_draft) ??
            widget.onApply(values, _patch))) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _session.dispose();
    for (final c in _textControllers.values) {
      c.dispose();
    }
    widget.onPreview?.call(null);
    super.dispose();
  }

  Future<void> _editOpeningCasing() async {
    final library = FenestrationLibraryService.instance;
    final selectedStyle = texts['styleId'];
    var style =
        (selectedStyle != null && selectedStyle != _common('styleId')
            ? library.getStyleById(selectedStyle)
            : null) ??
        library.styleForOpening(records.first);
    if (texts['openingCasing'] case final encoded?) {
      style = style.withCasingDimensions(jsonDecode(encoded) as Map<String, dynamic>);
    }
    final result = await showArchitectOpeningCasing(
      context,
      enabled: true,
      style: style.copyWith(
        defaultWidth: values['width'] ?? (records.first['width'] as num).toDouble(),
        defaultHeight: values['height'] ?? (records.first['height'] as num).toDouble(),
        defaultSillHeight:
            values['sillHeight'] ?? (records.first['sillHeight'] as num? ?? 0).toDouble(),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      texts['hasCasing'] = '${result.hasCasing}';
      if (result.hasCasing) {
        texts['openingCasing'] = jsonEncode(result.casingDimensions);
      }
    });
  }

  Widget _textField(String key, String label) => TextFormField(
    key: ValueKey('architect-property-$key'),
    controller: _textControllers.putIfAbsent(
      key,
      () => TextEditingController(
        text: texts[key] ?? _common(key)?.toString() ?? '',
      ),
    ),
    decoration: InputDecoration(
      labelText: label,
      hintText: records.length > 1 && _common(key) == null
          ? context.l10n.wallMixedValue
          : null,
    ),
    onChanged: (v) {
      texts[key] = v;
      _inputDirty = true;
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 300), () {
        if (mounted) _preview();
      });
    },
  );

  Widget _scroll(List<Widget> children) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: children,
    ),
  );
  ArchitectWallType _wallType() {
    final w = widget.project.activeStorey.walls.firstWhere(
      (w) => widget.elementIds.contains(w.id),
    );
    return ArchitectWallType(
      id: 'properties-${w.id}',
      name: '',
      isCatalogType: false,
      layers: w.resolvedLayers,
      system: w.system,
      totalThickness: w.thickness,
      parapetFinish: w.parapetFinish,
      railing: w.railing,
      customHeight: w.height,
      usage: w.isParapet
          ? WallUsage.parapet
          : w.isExterior
          ? WallUsage.exterior
          : WallUsage.interior,
      location: w.isExterior
          ? ArchitectWallLocation.exterior
          : ArchitectWallLocation.interior,
    );
  }

  Future<void> _pickType() async {
    final result = await showArchitectWallTypePicker(
      context,
      types: ArchitectWallLibrary.available(
        widget.project.wallTypes,
      ).where((t) => t.isParapet == _wallType().isParapet).toList(),
      activeType: _composition ?? _wallType(),
      unit: widget.project.units,
      projectId: widget.project.id,
    );
    if (result != null && mounted) {
      setState(() {
        _typeVersion++;
        _composition = result.type;
        _compositionChanged = true;
      });
    }
  }

  Widget _choice(
    String key,
    String label,
    Map<String, String> options, {
    Widget Function(String)? leading,
  }) =>
      DropdownButtonFormField<String>(
        key: ValueKey('architect-property-$key-${_initialText(key)}'),
        isExpanded: true,
        initialValue: texts[key] ?? _common(key)?.toString(),
        decoration: InputDecoration(
          labelText: label,
          hintText: context.l10n.wallMixedValue,
        ),
        items: [
          for (final e in options.entries)
            DropdownMenuItem(
              value: e.key,
              child: leading == null
                  ? Text(e.value)
                  : Row(
                      children: [
                        leading(e.key),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(e.value, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
            ),
        ],
        onChanged: (v) {
          if (v != null) setState(() => texts[key] = v);
        },
      );
  bool get _isText => widget.elementIds.every(
    (id) => widget.project.activeStorey.annotations.any((a) => a.id == id),
  );
  bool get _isLevel => widget.elementIds.every(
    (id) => widget.project.activeStorey.elevationMarkers.any((a) => a.id == id),
  );
  bool get _isSlopeArrow => widget.elementIds.every(
    (id) =>
        widget.project.activeStorey.roofs.any(
          (r) => r.slopeArrows.any((a) => a.id == id),
        ) ||
        widget.project.activeStorey.pathways.any(
          (p) => p.slopeArrows.any((a) => a.id == id),
        ),
  );
  double? _paperTextMm;
  bool _resetTextSize = false;
  ArchitectUnit? _projectLevelUnits;
  int? _projectLevelDecimals;
  String get _viewKey =>
      widget.viewKey ?? 'plan:${widget.project.activeStoreyId}';
  int get _scale =>
      widget.drawingScale ??
      widget.project.document.annotationScaleFor(
        _viewKey,
        widget.project.dimensionScale.denominator,
      );
  ArchitectUnit get _levelUnit =>
      ArchitectUnit.values
          .where(
            (u) => u.name == (texts['levelUnits'] ?? _common('levelUnits')),
          )
          .firstOrNull ??
      _projectLevelUnits ??
      widget.project.levelUnits;
  int get _levelDigits =>
      int.tryParse(
        texts['levelDecimals'] ?? '${_common('levelDecimals') ?? ''}',
      ) ??
      _projectLevelDecimals ??
      widget.project.levelDecimals;

  // === SECTION: [SEC-07-CORE] CORE OPERATIONS & HELPERS ===
  // --- SUBSECTION: [TAG:ARCH_PROPS_TEXT_FIELDS] Core Operations & Helpers: `_textFields`, `_levelFields`, `_title` (3 methods) ---
  ArchitectAnnotationRole _annotationRole(String id) {
    final annotation = widget.project.activeStorey.annotations
        .where((a) => a.id == id)
        .firstOrNull;
    return annotation == null
        ? ArchitectAnnotationRole.ordinary
        : ArchitectAnnotationLayout.roleFor(annotation);
  }

  List<Widget> _textFields(AppLocalizations l) {
    final heights = {
      for (final id in widget.elementIds)
        widget.project.document.textMm(
          _viewKey,
          id,
          _annotationRole(id),
          _scale,
        ),
    };
    return [
      ArchitectNumericFormField(
        fieldKey: ValueKey('architect-property-paper-text-$_resetTextSize'),
        initialValue: _resetTextSize
            ? null
            : (heights.length == 1 ? heights.single.toStringAsFixed(2) : ''),
        title: l.architectTextPaperHeight,
        unitLabel: 'mm',
        decimals: 2,
        min: .000001,
        decoration: InputDecoration(
          labelText: l.architectTextPaperHeight,
          hintText: l.wallMixedValue,
        ),
        validator: (v) =>
            _resetTextSize || v == null || v.isEmpty && heights.length != 1
            ? null
            : double.tryParse(v.replaceAll(',', '.'))?.isFinite == true &&
                  (double.tryParse(v.replaceAll(',', '.')) ?? 0) > 0
            ? null
            : l.propertiesInvalid,
        onChanged: (v) => setState(() {
          _paperTextMm = double.tryParse(v.replaceAll(',', '.'));
          _resetTextSize = false;
          _inputDirty = true;
        }),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: () => setState(() {
            _paperTextMm = null;
            _resetTextSize = true;
          }),
          child: Text(l.architectAnnotationReset),
        ),
      ),
      _choice('alignment', l.architectTextAlignment, {
        'left': l.architectTextLeft,
        'center': l.architectTextCenter,
        'right': l.architectTextRight,
      }),
      _choice('fontWeight', l.architectTextWeight, {
        '400': l.architectTextRegular,
        '600': l.architectTextSemibold,
        '700': l.architectTextBold,
        if (_common('fontWeight') != null &&
            ![400, 600, 700].contains(_common('fontWeight')))
          '${_common('fontWeight')}': '${_common('fontWeight')}',
      }),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.architectTextItalic),
        value: (texts['italic'] ?? '${_common('italic')}') == 'true',
        onChanged: (v) => setState(() => texts['italic'] = '$v'),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.architectTextUnderline),
        value: (texts['underline'] ?? '${_common('underline')}') == 'true',
        onChanged: (v) => setState(() => texts['underline'] = '$v'),
      ),
      CheckboxListTile(
        key: const ValueKey('architect-property-text-border'),
        contentPadding: EdgeInsets.zero,
        title: Text(l.architectTextBorder),
        value: (texts['bordered'] ?? '${_common('bordered')}') == 'true',
        onChanged: (v) => setState(() => texts['bordered'] = '$v'),
      ),
      if (widget.elementIds.isNotEmpty &&
          widget.elementIds.every(
            (id) => widget.project.activeStorey.annotations.any(
              (a) => a.id == id && a.hasLeader,
            ),
          ))
        _choice('leaderArrowStyle', l.architectToolLeader, {
          ArchitectLineEndCap.arrowFilled.name: l.architectLineCapArrowFilled,
          ArchitectLineEndCap.dotFilled.name: l.architectLineCapDotFilled,
          ArchitectLineEndCap.arrowOpen.name: l.architectLineCapArrowOpen,
          ArchitectLineEndCap.dotOpen.name: l.architectLineCapDotOpen,
          ArchitectLineEndCap.tick.name: l.architectLineCapTick,
        }),
      ArchitectDrawingColorPicker(
        value: ArchitectDrawingColor(
          int.tryParse(texts['textColor'] ?? '') ??
              (_common('colorValue') as num?)?.toInt() ??
              0xFF212121,
        ),
        onChanged: (v) => setState(() => texts['textColor'] = '${v.argb}'),
      ),
    ];
  }

  List<Widget> _slopeArrowFields(AppLocalizations l) => [
    _choice('direction', l.architectRoofDirection, {
      RoofSlopeDirection.downslope.name: l.architectRoofSlopeDownslope,
      RoofSlopeDirection.upslope.name: l.architectRoofSlopeUpslope,
    }),
    ArchitectDrawingColorPicker(
      key: const ValueKey('architect-property-slope-color'),
      value: ArchitectDrawingColor(
        int.tryParse(texts['textColor'] ?? '') ??
            (_common('colorValue') as num?)?.toInt() ??
            0xFF212121,
      ),
      onChanged: (v) => setState(() => texts['textColor'] = '${v.argb}'),
    ),
  ];

  List<Widget> _levelFields(AppLocalizations l) => [
    _choice(
      'symbol',
      l.architectLevelSymbol,
      {
        for (final entry in architectLevelSymbolLabels(
          l,
          showProjectionSymbols: widget.project.activeStoreyId.startsWith('view:') ||
              records.any((r) => ArchitectLevelSymbol.values.any(
                (symbol) => symbol.hasVerticalLine && symbol.name == r['symbol'],
              )),
        ).entries)
          entry.key.name: entry.value,
      },
      leading: (name) => ArchitectLevelSymbolIcon(
        symbol: ArchitectLevelSymbol.values.byName(name),
      ),
    ),
    if (_viewKey.startsWith('elevation:'))
      SwitchListTile(
        key: const ValueKey('architect-property-level-absolute'),
        contentPadding: EdgeInsets.zero,
        title: Text(l.architectTerrainAbsoluteElevation),
        value: bool.tryParse(texts['showAbsoluteElevation'] ?? '') ??
            widget.project.activeStorey.elevationMarkers
                .where((marker) => widget.elementIds.contains(marker.id))
                .every((marker) => marker
                    .copyWith(elevation: fields['elevation'])
                    .showsAbsoluteOnFacade),
        onChanged: (enabled) => setState(
          () => texts['showAbsoluteElevation'] = enabled.toString(),
        ),
      ),
    _choice('levelUnits', l.architectLevelFormat, {
      'inherit': l.architectInheritProject,
      for (final u in ArchitectUnit.values) u.name: u.symbol,
    }),
    _choice('levelDecimals', l.architectPrecision, {
      'inherit': l.architectInheritProject,
      for (var i = 0; i <= 4; i++) '$i': '$i',
    }),
    ExpansionTile(
      key: const ValueKey('architect-level-project-settings'),
      tilePadding: EdgeInsets.zero,
      title: Text(l.architectProjectLevelSettings),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            DropdownButtonFormField<ArchitectUnit>(
              key: const ValueKey('architect-project-level-units'),
              isExpanded: true,
              initialValue: _projectLevelUnits ?? widget.project.levelUnits,
              decoration: InputDecoration(labelText: l.architectLevelFormat),
              items: [
                for (final u in ArchitectUnit.values)
                  DropdownMenuItem(value: u, child: Text(u.symbol)),
              ],
              onChanged: (u) => setState(() => _projectLevelUnits = u),
            ),
            DropdownButtonFormField<int>(
              key: const ValueKey('architect-project-level-decimals'),
              isExpanded: true,
              initialValue: _projectLevelDecimals ?? widget.project.levelDecimals,
              decoration: InputDecoration(labelText: l.architectPrecision),
              items: [
                for (var i = 0; i <= 4; i++)
                  DropdownMenuItem(value: i, child: Text('$i')),
              ],
              onChanged: (n) => setState(() => _projectLevelDecimals = n),
            ),
          ],
        ),
      ],
    ),
  ];

  String _title(AppLocalizations l) {
    final s = widget.project.activeStorey, ids = widget.elementIds;
    final name = ids.every((id) => s.walls.any((e) => e.id == id))
        ? l.architectToolWall
        : ids.every((id) => s.walls.any((w) => w.doors.any((e) => e.id == id)))
        ? l.architectToolDoor
        : ids.every(
            (id) => s.walls.any((w) => w.windows.any((e) => e.id == id)),
          )
        ? l.architectToolWindow
        : ids.every((id) => s.columns.any((e) => e.id == id))
        ? l.architectToolColumn
        : ids.every((id) => s.beams.any((e) => e.id == id))
        ? l.architectToolBeam
        : ids.every((id) => s.slabs.any((e) => e.id == id))
        ? l.architectToolSlab
        : ids.every((id) => s.zones.any((e) => e.id == id && e.isApartment))
        ? l.architectToolApartment
        : ids.every((id) => s.zones.any((e) => e.id == id))
        ? l.architectToolZone
        : ids.every((id) => s.floorDrains.any((e) => e.id == id))
        ? l.architectToolFloorDrain
        : ids.every((id) => s.openings.any((e) => e.id == id))
        ? l.architectToolOpening
        : ids.every((id) => s.annotations.any((e) => e.id == id))
        ? l.architectToolText
        : ids.every((id) => s.dimensions.any((e) => e.id == id))
        ? l.architectToolDimension
        : ids.every((id) => s.elevationMarkers.any((e) => e.id == id))
        ? l.architectToolLevel
        : ids.every(
            (id) =>
                s.roofs.any((r) => r.slopeArrows.any((a) => a.id == id)) ||
                s.pathways.any((p) => p.slopeArrows.any((a) => a.id == id)),
          )
        ? l.architectToolRoofSlope
        : ids.every((id) => widget.project.gridAxes.any((e) => e.id == id))
        ? l.architectToolAxis
        : ids.every(
            (id) => s.cadPrimitives.any(
              (e) => e.id == id && e.type == CadPrimitiveType.hatch,
            ),
          )
        ? l.architectToolHatch
        : _supportsMask
        ? l.architectToolMask
        : l.architectProperties;
    return ids.length == 1 ? name : l.propertiesSelection(name, ids.length);
  }

  // === SECTION: [SEC-08-BUILD] WIDGET BUILD & HUD LAYOUT ===
  // --- SUBSECTION: [TAG:ARCH_PROPS_BUILD_LAYOUT] Widget Build & HUD Layout: `build` (1 methods) ---
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final walls = _areWalls;
    final isDoor = records.every(
      (e) => e.containsKey('offsetRatio') && e.containsKey('isHingeLeft'),
    );
    final isWindow = records.every(
      (e) => e.containsKey('offsetRatio') && e.containsKey('panesCount'),
    );
    final isZone = records.every((e) => e.containsKey('floorFinish'));
    final pages = <Widget>[];
    if (!walls) {
      pages.add(
        _scroll([
          if (_isText) ..._textFields(l),
          if (_isLevel) ...[
            if (fields.containsKey('elevation')) numberField('elevation', false),
            _textField('label', l.architectPropertyName),
            ..._levelFields(l),
          ],
          if (_isSlopeArrow) ..._slopeArrowFields(l),
          if (_areGridAxes) ...() {
            final axes = widget.project.gridAxes
                .where((a) => widget.elementIds.contains(a.id))
                .toList();
            bool? triState(String key, bool Function(dynamic) get) {
              if (texts.containsKey(key)) return texts[key] == 'true';
              final vals = axes.map(get).toSet();
              return vals.length == 1 ? vals.single : null;
            }
            return [
              CheckboxListTile(
                key: const ValueKey('architect-property-axis-align-extents'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                tristate: true,
                title: Text(l.architectAxisAutoAlignExtents),
                value: triState('alignExtents', (a) => a.alignExtents),
                onChanged: (v) => setState(() {
                  texts['alignExtents'] = '${v ?? false}';
                }),
              ),
              CheckboxListTile(
                key: const ValueKey('architect-property-axis-bubble-start'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                tristate: true,
                title: Text(l.architectAxisBubbleStart),
                value: triState('bubbleAtStart', (a) => a.bubbleAtStart),
                onChanged: (v) => setState(() {
                  texts['bubbleAtStart'] = '${v ?? false}';
                }),
              ),
              CheckboxListTile(
                key: const ValueKey('architect-property-axis-bubble-end'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                tristate: true,
                title: Text(l.architectAxisBubbleEnd),
                value: triState('bubbleAtEnd', (a) => a.bubbleAtEnd),
                onChanged: (v) => setState(() {
                  texts['bubbleAtEnd'] = '${v ?? false}';
                }),
              ),
            ];
          }(),
          if (widget.elementIds.every(
            (id) => widget.project.activeStorey.cadPrimitives.any(
              (p) => p.id == id && p.type == CadPrimitiveType.polyline,
            ),
          ))
            CheckboxListTile(
              key: const ValueKey('architect-property-closed'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.architectPolylineClosed),
              value: (texts['closed'] ?? '${_common('closed')}') == 'true',
              onChanged: (v) => setState(() => texts['closed'] = '$v'),
            ),
          if (widget.elementIds.every(
            (id) => widget.project.activeStorey.cadPrimitives.any(
              (p) => p.id == id && (p.type == CadPrimitiveType.line || p.type == CadPrimitiveType.arc),
            ),
          )) ...[
            DropdownButtonFormField<ArchitectLineEndCap>(
              isExpanded: true,
              decoration: InputDecoration(labelText: l.architectLineStartCap),
              value:
                  ArchitectLineEndCap.values
                      .where(
                        (c) =>
                            c.name ==
                            (texts['startCap'] ?? _common('startCap')),
                      )
                      .firstOrNull ??
                  ArchitectLineEndCap.none,
              items: [
                DropdownMenuItem(
                  value: ArchitectLineEndCap.none,
                  child: Text(l.architectLineCapNone),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.arrowFilled,
                  child: Text(l.architectLineCapArrowFilled),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.arrowOpen,
                  child: Text(l.architectLineCapArrowOpen),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.dotFilled,
                  child: Text(l.architectLineCapDotFilled),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.dotOpen,
                  child: Text(l.architectLineCapDotOpen),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.tick,
                  child: Text(l.architectLineCapTick),
                ),
              ],
              onChanged: (v) => setState(() => texts['startCap'] = v?.name ?? 'none'),
            ),
            DropdownButtonFormField<ArchitectLineEndCap>(
              isExpanded: true,
              decoration: InputDecoration(labelText: l.architectLineEndCap),
              value:
                  ArchitectLineEndCap.values
                      .where(
                        (c) => c.name == (texts['endCap'] ?? _common('endCap')),
                      )
                      .firstOrNull ??
                  ArchitectLineEndCap.none,
              items: [
                DropdownMenuItem(
                  value: ArchitectLineEndCap.none,
                  child: Text(l.architectLineCapNone),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.arrowFilled,
                  child: Text(l.architectLineCapArrowFilled),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.arrowOpen,
                  child: Text(l.architectLineCapArrowOpen),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.dotFilled,
                  child: Text(l.architectLineCapDotFilled),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.dotOpen,
                  child: Text(l.architectLineCapDotOpen),
                ),
                DropdownMenuItem(
                  value: ArchitectLineEndCap.tick,
                  child: Text(l.architectLineCapTick),
                ),
              ],
              onChanged: (v) => setState(() => texts['endCap'] = v?.name ?? 'none'),
            ),
          ],
          for (final drain in widget.project.activeStorey.floorDrains.where(
            (d) => widget.elementIds.contains(d.id),
          ))
            for (final issue in ArchitectFloorDrainGeometry.field(
              drain,
              widget.project.activeStorey.walls,
            ).issues)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(switch (issue) {
                        ArchitectDrainIssue.outsideFloor =>
                          l.architectDrainOutsideFloor,
                        ArchitectDrainIssue.nearDoor =>
                          l.architectDrainNearDoor,
                        ArchitectDrainIssue.invalidSurface =>
                          l.architectDrainInvalidSurface,
                      }),
                    ),
                  ],
                ),
              ),
          if (widget.onScheduleTable != null) ...[
            OutlinedButton.icon(
              key: const ValueKey('architect-property-schedule-table'),
              onPressed: widget.onScheduleTable,
              icon: const AppIcon(AppIconId.schedule, size: 18),
              label: Text(l.architectZoneScheduleTitle),
            ),
          ],
          if (widget.onSlabLayers != null)
            OutlinedButton.icon(
              key: const ValueKey('architect-property-slab-layers'),
              onPressed: widget.onSlabLayers,
              icon: const AppIcon(AppIconId.layers),
              label: Text(l.slabLayers),
            ),
          if (isZone) ...[
            if (widget.elementIds.length == 1) ...[
              Builder(
                builder: (_) {
                  final zone = widget.project.activeStorey.zones
                      .where((z) => widget.elementIds.contains(z.id))
                      .firstOrNull;
                  return zone != null
                      ? _zoneMetricsBanner(zone, l)
                      : const SizedBox.shrink();
                },
              ),
            ],
            _zoneNumberAndNameFields(l),
            if (!widget.elementIds.every(
              (id) => widget.project.activeStorey.zones.any(
                (z) => z.id == id && z.isApartment,
              ),
            )) ...[
              const SizedBox(height: 8),
              _zoneCategoryField(l),
            ],
            numberField('clearHeight', false),
            if (!widget.elementIds.every(
              (id) => widget.project.activeStorey.zones.any(
                (z) => z.id == id && z.isApartment,
              ),
            )) ...[
              if (fields.containsKey('targetArea'))
                numberField('targetArea', false),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  l.architectZoneFinishes,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _zoneFinishField(
                'floorFinish',
                l.architectZoneFloorFinish,
                ArchitectZone.standardFloorFinishes(l),
              ),
              _zoneFinishField(
                'wallFinish',
                l.architectZoneWallFinish,
                ArchitectZone.standardWallFinishes(l),
              ),
              _zoneFinishField(
                'ceilingFinish',
                l.architectZoneCeilingFinish,
                ArchitectZone.standardCeilingFinishes(l),
              ),
              const SizedBox(height: 4),
              _zoneBoundaryModeSwitch(l),
            ],
          ],
          if (isDoor || isWindow) ...[
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: const ValueKey('architect-property-styleId'),
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l.architectFenestrationStyle,
                    ),
                    value: FenestrationLibraryService.instance
                            .getStylesForKind(
                              isDoor
                                  ? FenestrationKind.door
                                  : FenestrationKind.window,
                            )
                            .any(
                              (s) =>
                                  s.id ==
                                  (texts['styleId'] ?? _common('styleId')),
                            )
                        ? (texts['styleId'] ?? _common('styleId') as String?)
                        : null,
                    items: [
                      for (final s in FenestrationLibraryService.instance
                          .getStylesForKind(
                        isDoor ? FenestrationKind.door : FenestrationKind.window,
                      ))
                        DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            s.localizedName(l),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          texts['styleId'] = val;
                          if (!_preserveDimensionsOnStyleChange) {
                            final s = FenestrationLibraryService.instance
                                .getStyleById(val);
                            if (s != null) {
                              values['width'] = s.defaultWidth;
                              values['height'] = s.defaultHeight;
                              values['sillHeight'] = s.defaultSillHeight;
                            }
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: l.architectBrowseLibrary,
                  icon: const AppIcon(AppIconId.library, size: 20),
                  onPressed: () {
                    ArchitectComponentLibraryDialog.show(
                      context,
                      initialCategory: isDoor
                          ? ArchitectComponentCategory.doors
                          : ArchitectComponentCategory.windows,
                      onSelectFenestration: (style) {
                        setState(() {
                          texts['styleId'] = style.id;
                          if (!_preserveDimensionsOnStyleChange) {
                            values['width'] = style.defaultWidth;
                            values['height'] = style.defaultHeight;
                            values['sillHeight'] = style.defaultSillHeight;
                          }
                        });
                      },
                    );
                  },
                ),
              ],
            ),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                l.architectSkinOnly,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              subtitle: Text(
                l.architectSkinOnlyDesc,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              value: _preserveDimensionsOnStyleChange,
              onChanged: (v) =>
                  setState(() => _preserveDimensionsOnStyleChange = v ?? true),
            ),
            Builder(builder: (context) {
              final library = FenestrationLibraryService.instance;
              final draftStyleId = texts['styleId'];
              final style = draftStyleId != null && draftStyleId != _common('styleId')
                  ? library.getStyleById(draftStyleId)
                  : library.styleForOpening(records.first);
              final enabled = texts.containsKey('hasCasing')
                  ? texts['hasCasing'] == 'true'
                  : (_common('hasCasing') as bool? ?? style?.hasCasing ?? false);
              return Row(
                children: [
                  Expanded(
                    child: SwitchListTile.adaptive(
                      key: const ValueKey('architect-property-hasCasing'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.architectOpeningCasingTitle),
                      value: enabled,
                      onChanged: (value) {
                        if (value) {
                          _editOpeningCasing();
                        } else {
                          setState(() => texts['hasCasing'] = 'false');
                        }
                      },
                    ),
                  ),
                  if (enabled)
                    IconButton(
                      tooltip: l.architectOpeningCasingTitle,
                      icon: const Icon(Icons.tune),
                      onPressed: _editOpeningCasing,
                    ),
                ],
              );
            }),
          ],
          if ((isDoor || isWindow) && widget.elementIds.length == 1)
            ArchitectPropertiesPlanPreview(
              project: _draft,
              elementId: widget.elementIds.single,
            ),
          if (isDoor) ...[
            _textField('specId', l.architectDoorSpecId),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.architectDoorHingeSide,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                SegmentedButton<bool>(
                  expandedInsets: EdgeInsets.zero,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(
                        l.architectDoorHingeLeft,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text(
                        l.architectDoorHingeRight,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  emptySelectionAllowed: true,
                  selected: {
                    if (texts.containsKey('isHingeLeft'))
                      texts['isHingeLeft'] == 'true'
                    else if (_common('isHingeLeft') != null)
                      _common('isHingeLeft') as bool,
                  },
                  onSelectionChanged: (sel) {
                    if (sel.isNotEmpty) {
                      _setDoorOrientation('isHingeLeft', sel.first);
                    }
                  },
                  showSelectedIcon: false,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.architectDoorSwingDirection,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                SegmentedButton<bool>(
                  expandedInsets: EdgeInsets.zero,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(
                        l.architectDoorSwingIn,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text(
                        l.architectDoorSwingOut,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  emptySelectionAllowed: true,
                  selected: {
                    if (texts.containsKey('openInward'))
                      texts['openInward'] == 'true'
                    else if (_common('openInward') != null)
                      _common('openInward') as bool,
                  },
                  onSelectionChanged: (sel) {
                    if (sel.isNotEmpty) {
                      _setDoorOrientation('openInward', sel.first);
                    }
                  },
                  showSelectedIcon: false,
                ),
              ],
            ),
          ],
          if (isWindow) ...[
            ListTile(
              key: const ValueKey('architect-property-window-flip'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(l.architectWindowFlipSide),
              trailing: Checkbox(
                tristate: true,
                value: texts.containsKey('isFlipped')
                    ? texts['isFlipped'] == 'true'
                    : _common('isFlipped') as bool?,
                onChanged: (val) {
                  setState(() => texts['isFlipped'] = '${val ?? false}');
                },
              ),
            ),
          ],
          if (records.every(
            (e) =>
                widget.project.activeStorey.columns.any(
                  (c) => c.id == e['id'],
                ) ||
                widget.project.activeStorey.beams.any((b) => b.id == e['id']),
          )) ...[
            DropdownButtonFormField<String>(
              key: const ValueKey('architect-property-cutDisplayMode'),
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l.architectPropertyCutDisplay,
              ),
              initialValue:
                  texts['cutDisplayMode'] ??
                  (records
                              .map(
                                (e) => e['cutDisplayMode'] as String? ?? 'auto',
                              )
                              .toSet()
                              .length ==
                          1
                      ? (records.first['cutDisplayMode'] as String? ?? 'auto')
                      : null),
              items: [
                for (final mode in ArchitectCutDisplayMode.values)
                  DropdownMenuItem(
                    value: mode.name,
                    child: Text(switch (mode) {
                      ArchitectCutDisplayMode.auto => l.architectCutDisplayAuto,
                      ArchitectCutDisplayMode.projected =>
                        l.architectCutDisplayProjected,
                      ArchitectCutDisplayMode.cut => l.architectCutDisplayCut,
                      ArchitectCutDisplayMode.overhead =>
                        l.architectCutDisplayOverhead,
                    }),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => texts['cutDisplayMode'] = v);
              },
            ),
          ],
          if (_supportsHatch) ...[
            ArchitectHatchPicker(
              key: const ValueKey('architect-property-hatch'),
              value: _hatchPattern,
              colorValue: _hatchColor?.argb,
              customPatterns: widget.project.hatchPatterns,
              lineStyles: widget.project.lineStyles,
              onDeletePattern: (pattern) {
                if (pattern.isPreset) return;
                unawaited(ArchitectHatchPatternLibrary.delete(pattern.id));
                setState(() {
                  if (_hatchPattern?.id == pattern.id) {
                    _hatchPattern = ArchitectHatchPattern.diagonal;
                    texts['hatchPattern'] = jsonEncode(
                      ArchitectHatchPattern.diagonal.toJson(),
                    );
                  }
                });
              },
              onChanged: (pattern) {
                if (!pattern.isPreset) {
                  unawaited(ArchitectHatchPatternLibrary.save(pattern));
                }
                setState(() {
                  _hatchPattern = pattern;
                  texts['hatchPattern'] = jsonEncode(pattern.toJson());
                });
              },
            ),
            ArchitectDrawingColorPicker(
              key: const ValueKey('architect-property-hatch-color'),
              value: _hatchColor,
              onChanged: (color) => setState(() {
                _hatchColor = color;
                texts['drawingColor'] = jsonEncode(color.toJson());
              }),
            ),
            CheckboxListTile(
              key: const ValueKey('architect-property-hatch-border'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              tristate: true,
              title: Text(l.architectHatchBorder),
              value: _hatchBorder,
              onChanged: (v) => setState(() {
                _hatchBorder = v ?? false;
                texts['hatchBorder'] = '${v ?? false}';
              }),
            ),
          ],
          if (_supportsMask)
            CheckboxListTile(
              key: const ValueKey('architect-property-mask-border'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.architectMaskBorderShow),
              tristate: true,
              value: _maskBorder,
              onChanged: (value) => setState(() {
                _maskBorder = value ?? false;
                texts['maskBorder'] = '${value ?? false}';
              }),
            ),
          if (_supportsLineStyle)
            ArchitectLineStylePicker(
              key: const ValueKey('architect-property-line-style'),
              value: _lineStyle,
              customStyles: widget.project.lineStyles,
              onDeleteStyle: (style) {
                ArchitectLineStyleLibrary.delete(style.id);
                setState(() {
                  if (_lineStyle?.id == style.id) {
                    _lineStyle = ArchitectLineStyle.solid;
                    texts['lineStyle'] = jsonEncode(
                      ArchitectLineStyle.solid.toJson(),
                    );
                  }
                });
              },
              onChanged: (style) {
                if (!style.isPreset) {
                  unawaited(ArchitectLineStyleLibrary.save(style));
                }
                setState(() {
                  _lineStyle = style;
                  texts['lineStyle'] = jsonEncode(style.toJson());
                });
              },
            ),
          if (_supportsLineStyle)
            TextButton.icon(
              key: const ValueKey('architect-property-line-pattern'),
              icon: const AppIcon(AppIconId.properties),
              label: Text(l.architectLinePatternEditor),
              onPressed: () async {
                final current = _lineStyle ?? ArchitectLineStyle.presets[1];
                final edited = await showDialog<ArchitectLineStyle>(
                  context: context,
                  builder: (_) => ArchitectLinePatternEditor(
                    initial: current.isPreset
                        ? ArchitectLineStyle(
                            id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
                            name: current.label(l),
                            segmentsMm: current.isSolid
                                ? const [3, 1.5]
                                : current.segmentsMm,
                            symbol: current.symbol,
                          )
                        : current,
                  ),
                );
                if (edited != null && mounted) {
                  if (!edited.isPreset) {
                    unawaited(ArchitectLineStyleLibrary.save(edited));
                  }
                  setState(() {
                    _lineStyle = edited;
                    texts['lineStyle'] = jsonEncode(edited.toJson());
                  });
                }
              },
            ),
          if (!walls && !isZone)
            for (final key in [
              'width',
              'height',
              'depth',
              'thickness',
              'sillHeight',
              'baseOffset',
              'slopeDegrees',
              'rotationDeg',
              'size',
              'angle',
              'slopePercent',
              'strokeWidth',
              'hatchScale',
              'hatchAngle',
              'fontSize',
              'arrowLength',
              'elevation',
              'offsetDistance',
              'stepCount',
            ].where(fields.containsKey))
              if (!(key == 'elevation' && _isLevel) &&
                  !(key == 'depth' &&
                      widget.elementIds.every(
                        (id) => widget.project.activeStorey.columns.any(
                          (c) => c.id == id && c.shape.name == 'circular',
                        ),
                      )))
                numberField(key, false),
          if (!isZone)
            for (final key in ['name', 'label', 'text', 'customText'])
              if (!(key == 'label' && _isLevel) &&
                  records.every((e) => e.containsKey(key)))
                TextFormField(
                  key: ValueKey('architect-property-$key-${_initialText(key)}'),
                  controller: _textControllers.putIfAbsent(
                    key,
                    () => TextEditingController(
                      text: texts[key] ??
                          (records.map((e) => e[key]).toSet().length == 1
                              ? records.first[key] as String? ?? ''
                              : ''),
                    ),
                  ),
                  decoration: InputDecoration(
                    labelText: key == 'text' || key == 'customText'
                        ? l.architectToolText
                        : l.architectPropertyName,
                  ),
                  minLines: key == 'text' ? 3 : 1,
                  maxLines: key == 'text' ? null : 1,
                  onChanged: (v) {
                    texts[key] = v;
                    _inputDirty = true;
                    _timer?.cancel();
                    _timer = Timer(const Duration(milliseconds: 300), () {
                      if (mounted) _preview();
                    });
                  },
                ),
        ]),
      );
    } else {
      pages.add(
        _scroll([
          OutlinedButton(
            onPressed: _pickType,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    (_composition ?? _wallType()).catalogLabel(
                      l,
                      widget.project.units,
                    ),
                  ),
                ),
                const AppIcon(AppIconId.expandMore),
              ],
            ),
          ),
          if (normalWalls) ...[
            CheckboxListTile(
              key: const ValueKey('architect-property-followStoreyHeight'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.architectWallFollowStorey),
              tristate: true,
              value: isSlopedWall
                  ? false
                  : (texts.containsKey('followStoreyHeight')
                      ? texts['followStoreyHeight'] == 'true'
                      : _common('followStoreyHeight') as bool?),
              onChanged: isSlopedWall
                  ? null
                  : (v) => setState(() {
                      texts['followStoreyHeight'] = '${v ?? false}';
                      if (v == true) values.remove('height');
                    }),
            ),
            CheckboxListTile(
              key: const ValueKey('architect-property-slopedTop'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.architectWallSlopedTop),
              subtitle: Text(l.architectWallSlopedTopHelp),
              value: isSlopedWall,
              onChanged: (v) => setState(() {
                if (v == true) {
                  final curH = values['height'] ??
                      (records.first['height'] as num?)?.toDouble() ??
                      widget.project.activeStorey.height;
                  values['endHeight'] = curH + 1.0;
                  _cleared.remove('endHeight');
                  texts['followStoreyHeight'] = 'false';
                  texts['clipToRoof'] = 'false';
                } else {
                  values.remove('endHeight');
                  _cleared.add('endHeight');
                }
              }),
            ),
          ],
          numberField('height', true),
          if (isSlopedWall) ...[
            numberField('endHeight', false),
            CheckboxListTile(
              key: const ValueKey('architect-property-clipToRoof'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.architectWallClipToRoof),
              value: texts.containsKey('clipToRoof')
                  ? texts['clipToRoof'] == 'true'
                  : (_common('clipToRoof') as bool? ?? true),
              onChanged: (v) => setState(() {
                texts['clipToRoof'] = '${v ?? true}';
              }),
            ),
            () {
              final h1 =
                  fieldValue('height') ?? widget.project.activeStorey.height;
              final h2 = fieldValue('endHeight') ?? h1;
              final wall = widget.project.activeStorey.walls
                  .where((w) => widget.elementIds.contains(w.id))
                  .firstOrNull;
              final len = wall?.length ?? 1.0;
              final deg = len > 1e-4
                  ? (math.atan2((h2 - h1).abs(), len) * 180 / math.pi)
                  : 0.0;
              final pct = len > 1e-4 ? (((h2 - h1).abs() / len) * 100) : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l.architectWallCalculatedSlope(
                    deg.toStringAsFixed(1),
                    pct.toStringAsFixed(1),
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              );
            }(),
          ],
          numberField('baseOffset', false),
          if (_areWalls) numberField('tiltAngle', false),
          if (fields.containsKey('arcRadius')) numberField('arcRadius', false),
          if (normalWalls)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: DropdownButtonFormField<String>(
                key: const ValueKey('architect-property-location'),
                isExpanded: true,
                initialValue: texts['locationMode'] == 'automatic'
                    ? 'automatic'
                    : texts['location'] ??
                          (records
                                      .map(
                                        (e) => e['locationMode'] == 'manual'
                                            ? e['location']
                                            : 'automatic',
                                      )
                                      .toSet()
                                      .length ==
                                  1
                              ? (records.first['locationMode'] == 'manual'
                                    ? records.first['location'] as String
                                    : 'automatic')
                              : null),
                decoration: InputDecoration(
                  labelText: l.wallLocation,
                  hintText: l.wallMixedValue,
                ),
                items: [
                  for (final e in {
                    'automatic': l.wallAutomatic,
                    'exterior': l.wallExterior,
                    'interior': l.wallInterior,
                  }.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() {
                  if (v == null) return;
                  texts['locationMode'] = v == 'automatic'
                      ? 'automatic'
                      : 'manual';
                  if (v == 'automatic') {
                    texts.remove('location');
                  } else {
                    texts['location'] = v;
                  }
                }),
              ),
            ),
        ]),
      );
      final compositions = widget.project.activeStorey.walls
          .where((w) => widget.elementIds.contains(w.id))
          .map(
            (w) => jsonEncode([
              w.system.toJson(),
              w.railing?.toJson(),
              w.resolvedLayers.map((l) => l.toJson()..remove('id')).toList(),
            ]),
          )
          .toSet();
      pages.add(
        compositions.length > 1 && _composition == null
            ? _scroll([
                Text(l.wallMixedValue),
                const SizedBox(height: 8),
                Text(l.propertiesMixedCompositionHelp),
                TextButton(onPressed: _pickType, child: Text(l.wallChooseType)),
              ])
            : widget.onApplyProject != null
            ? ArchitectWallCompositionEditor(
                key: ValueKey('composition-$_typeVersion'),
                embedded: true,
                editorHandle: _compositionHandle,
                project: widget.project,
                type: _composition ?? _wallType(),
                allowTypeSelection: true,
                plinth: widget.project.activeStorey.walls
                    .firstWhere((w) => widget.elementIds.contains(w.id))
                    .plinth,
                plinths: widget.project.activeStorey.walls
                    .where((w) => widget.elementIds.contains(w.id))
                    .map((w) => w.plinth)
                    .toList(),
                onDraftChanged: (type, region, changed) {
                  if (!changed && (region == null || region.isEmpty)) return;
                  setState(() {
                    _composition = type;
                    _region = region;
                    _compositionChanged = changed;
                  });
                },
                onApply: (type, region, changed) {
                  setState(() {
                    _composition = type;
                    _region = region;
                    _compositionChanged = changed;
                  });
                  return false;
                },
              )
            : _scroll([
                materialField('coreMaterial'),
                const SizedBox(height: 16),
                numberField('coreThickness', true),
                materialField('insulationMaterial'),
                const SizedBox(height: 16),
                numberField('insulationThicknessOverride', true),
                numberField('thickness', true),
              ]),
      );
      pages.add(
        _scroll([
          _choice('exteriorSideMode', l.wallExteriorSideLabel, {
            'automatic': l.wallAutomatic,
            'manual': l.wallManual,
          }),
          OutlinedButton.icon(
            key: const ValueKey('architect-property-flipSide'),
            icon: const AppIcon(AppIconId.flipHorizontal),
            label: Text(l.architectWallFlipSide),
            onPressed: () => setState(() {
              texts['exteriorSideMode'] = 'manual';
              if (_common('exteriorSide') == null) {
                _flipMixed = !_flipMixed;
                return;
              }
              texts['exteriorSide'] =
                  (texts['exteriorSide'] ?? _common('exteriorSide')) == 'right'
                  ? 'left'
                  : 'right';
            }),
          ),
          _choice('referenceLine', l.architectWallLeadingLine, {
            'center': l.architectWallReferenceCenter,
            'inner': l.architectWallReferenceInner,
            'outer': l.architectWallReferenceOuter,
          }),
          CheckboxListTile(
            key: const ValueKey('architect-preserve-wall-position'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.architectPreserveWallPosition),
            value: _preserveWallPosition,
            onChanged: (value) =>
                setState(() => _preserveWallPosition = value ?? true),
          ),
          _choice('cutDisplayMode', l.architectPropertyCutDisplay, {
            'auto': l.architectCutDisplayAuto,
            'projected': l.architectCutDisplayProjected,
            'cut': l.architectCutDisplayCut,
            'overhead': l.architectCutDisplayOverhead,
          }),
          if (records.length == 1 &&
              (records.first['system'] as Map?)?['kind'] == 'sandwichPanels')
            ExpansionTile(
              key: const ValueKey('wall-panel-supports'),
              tilePadding: EdgeInsets.zero,
              title: Text(l.wallColumnSupports),
              children: [
                ArchitectNumericFormField(
                  fieldKey: const ValueKey('wall-panel-offset'),
                  initialValue: widget.project.units
                      .toUnit(
                        (panelPlacement['mountingOffset'] as num?)
                                ?.toDouble() ??
                            0,
                      )
                      .toString(),
                  title: l.wallMountingOffset,
                  unitLabel: widget.project.units.symbol,
                  decimals: architectNumericDecimals(widget.project.units),
                  allowNegative: true,
                  decoration: InputDecoration(
                    labelText: l.wallMountingOffset,
                    suffixText: widget.project.units.symbol,
                  ),
                  onChanged: (text) {
                    final value = double.tryParse(text.replaceAll(',', '.'));
                    if (value != null && value.isFinite) {
                      updatePanelPlacement({
                        'mountingOffset': widget.project.units.fromUnit(value),
                      });
                    }
                  },
                ),
                for (final column in widget.project.activeStorey.columns)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(column.label),
                    value: (panelPlacement['columnIds'] as List? ?? [])
                        .contains(column.id),
                    onChanged: (value) {
                      final ids = Set<String>.from(
                        panelPlacement['columnIds'] as List? ?? [],
                      );
                      if (value == true) {
                        ids.add(column.id);
                      } else {
                        ids.remove(column.id);
                      }
                      updatePanelPlacement({'columnIds': ids.toList()});
                    },
                  ),
                if ((panelPlacement['columnIds'] as List? ?? []).any(
                  (id) => !widget.project.activeStorey.columns.any(
                    (c) => c.id == id,
                  ),
                )) ...[
                  Text(l.wallMissingSupports),
                  TextButton(
                    key: const ValueKey('wall-panel-remove-missing'),
                    onPressed: () => updatePanelPlacement({
                      'columnIds': [
                        for (final id
                            in panelPlacement['columnIds'] as List? ?? [])
                          if (widget.project.activeStorey.columns.any(
                            (c) => c.id == id,
                          ))
                            id,
                      ],
                    }),
                    child: Text(l.wallRemoveMissingSupports),
                  ),
                ],
              ],
            ),
        ]),
      );
    }
    // [TAG:ARCH_WALL_TEXTURES] The texture tab uses the same draft and save path.
    if (walls && _tab == 3) {
      final selected = widget.project.activeStorey.walls
          .where((wall) => widget.elementIds.contains(wall.id));
      final exterior = selected.map((wall) => wall.exteriorTexture).toSet();
      final interior = selected.map((wall) => wall.interiorTexture).toSet();
      final oldExterior = exterior.length == 1 ? exterior.single : null;
      final oldInterior = interior.length == 1 ? interior.single : null;
      pages.add(_scroll([
        ArchitectTextureChoices(
          label: l.architectWallExterior,
          options: ArchitectSurfaceTexture.wall,
          selected: _exteriorTexture ?? oldExterior,
          onSelected: (value) => setState(() {
            _exteriorTexture = value == oldExterior ? null : value;
          }),
        ),
        ArchitectTextureChoices(
          label: l.architectTextureInterior,
          options: ArchitectSurfaceTexture.wall,
          selected: _interiorTexture ?? oldInterior,
          onSelected: (value) => setState(() {
            _interiorTexture = value == oldInterior ? null : value;
          }),
        ),
      ]));
    } else if (walls) {
      pages.add(const SizedBox.shrink());
    }
    return ArchitectPropertiesShell(
      key: _shell,
      title: _title(l),
      subtitle: widget.project.activeStorey.name,
      isDirty: () => _dirty,
      onSave: _save,
      navigation: walls
          ? LayoutBuilder(
              builder: (context, constraints) {
                final labels = [
                  l.propertiesBasic,
                  l.roofUiAssembly,
                  l.propertiesMore,
                  l.architectTextures,
                ];
                Widget tab(int index) => TextButton(
                  key: ValueKey('properties-tab-$index'),
                  style: TextButton.styleFrom(
                    foregroundColor: _tab == index
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    shape: const RoundedRectangleBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  onPressed: () => setState(() {
                    _tab = index;
                    if (index > 0) _shell.currentState?.expand();
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: _tab == index
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Text(
                      labels[index],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
                final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final narrow = constraints.maxWidth / textScale < 280;
                if (narrow && MediaQuery.viewInsetsOf(context).bottom > 0) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [for (var i = 0; i < labels.length; i++) tab(i)],
                    ),
                  );
                }
                final columns = narrow ? 2 : 4;
                return Wrap(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      SizedBox(
                        width: constraints.maxWidth / columns,
                        child: tab(i),
                      ),
                  ],
                );
              },
            )
          : null,
      content: Form(
        key: _form,
        onChanged: () => _inputDirty = true,
        child: Column(
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: IndexedStack(index: _tab, children: pages),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const ValueKey('architect-properties-save'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
