import 'dart:convert';

import '../models/architect_project.dart';
import '../rendering/architect_2d_painter.dart' show ArchitectTool;

/// Session-only defaults for drawing another element of a picked type.
/// Identity, geometry, hosted elements and user-entered names never transfer.
class ArchitectDraftingSeed {
  final ArchitectTool tool;
  final Map<String, dynamic> values;

  ArchitectDraftingSeed._(this.tool, Map<String, dynamic> record)
    : values = Map.unmodifiable(
        jsonDecode(jsonEncode(record)) as Map<String, dynamic>,
      );

  static ArchitectTool? toolFor(ArchitectProject project, String id) {
    for (final (tool, record) in _records(project.toJson())) {
      if (record['id'] == id) return tool;
    }
    return null;
  }

  static ArchitectDraftingSeed? fromSelection(
    ArchitectProject project,
    String id,
  ) {
    for (final (tool, record) in _records(project.toJson())) {
      if (record['id'] == id) return ArchitectDraftingSeed._(tool, record);
    }
    return null;
  }

  /// Fields controlled by the live drafting UI take precedence over the seed.
  /// The host hydrates these controls when drawing starts, so later edits work.
  ArchitectProject apply(ArchitectProject previous, ArchitectProject next) {
    final existing = {
      for (final (_, record) in _records(previous.toJson())) record['id'],
    };
    final json = next.toJson();
    var changed = false;
    final keys = _inherited[tool] ?? const <String>{};
    for (final (kind, record) in _records(json)) {
      if (kind != tool || existing.contains(record['id'])) continue;
      for (final key in keys) {
        if (values.containsKey(key)) {
          record[key] = values[key];
          changed = true;
        }
      }
    }
    var result = changed ? ArchitectProject.fromJson(json) : next;
    if (tool == ArchitectTool.text && values['id'] is String) {
      final copies = <String, String>{};
      for (final (kind, record) in _records(json)) {
        if (kind == tool && !existing.contains(record['id'])) {
          copies[values['id'] as String] = record['id'] as String;
          result = result.copyWith(
            document: result.document.copyElementOverrides(copies),
          );
        }
      }
    }
    return result;
  }

  // Only properties not already supplied by the live tool's controls belong here.
  static const _inherited = <ArchitectTool, Set<String>>{
    ArchitectTool.wall: {
      'height',
      'baseOffset',
      'followStoreyHeight',
      'coreMaterial',
      'insulationMaterial',
      'parapet',
      'parapetFinish',
      'cutDisplayMode',
    },
    ArchitectTool.door: {'frameThickness', 'leafThickness', 'openAngleDeg'},
    ArchitectTool.window: {'frameThickness', 'panesCount', 'isFlipped'},
    ArchitectTool.column: {'cutDisplayMode'},
    ArchitectTool.beam: {'cutDisplayMode'},
    ArchitectTool.slab: {
      'thickness',
      'assemblyId',
      'coreTopOffset',
      'finishedFloorOffset',
      'slopeDirection',
    },
    ArchitectTool.ceiling: {
      'type',
      'dropFromUpperSlab',
      'panelThickness',
      'gridSystemHeight',
      'hasInsulation',
      'insulationThickness',
      'tileWidth',
      'tileLength',
      'gridAngle',
      'gridCentered',
      'armstrongProfile',
      'gypsumVariant',
      'doubleBoard',
      'showLabel',
      'showElevationMarker',
    },
    ArchitectTool.opening: {},
    ArchitectTool.stair: {},
    ArchitectTool.component: {'elevationOffset', 'visibleInSection'},
    ArchitectTool.services: {'elevationOffset', 'visibleInSection'},
    ArchitectTool.zone: {
      'floorFinish',
      'wallFinish',
      'ceilingFinish',
      'clearHeight',
      'targetArea',
      'customColorValue',
    },
    ArchitectTool.apartment: {'clearHeight', 'customColorValue'},
    ArchitectTool.dimension: {},
    ArchitectTool.level: {'symbol', 'levelUnits', 'levelDecimals'},
    ArchitectTool.text: {
      'fontSize',
      'rotationDeg',
      'alignment',
      'fontWeight',
      'italic',
      'underline',
      'colorValue',
    },
    ArchitectTool.cadLine: {'colorValue', 'colorPresetId', 'strokeWidth'},
    ArchitectTool.cadRect: {'colorValue', 'colorPresetId', 'strokeWidth'},
    ArchitectTool.cadCircle: {'colorValue', 'colorPresetId', 'strokeWidth'},
    ArchitectTool.hatch: {'hatchScale', 'hatchAngle', 'hatchBorder'},
    ArchitectTool.mask: {'maskBorder', 'lineStyle'},
    ArchitectTool.axis: {'bubbleAtStart', 'bubbleAtEnd'},
    ArchitectTool.section: {'viewDepth', 'visibility'},
    ArchitectTool.elevation: {'viewDepth'},
    ArchitectTool.pathway: {
      'width',
      'curbMode',
      'curbWidth',
      'curbHeight',
      'thickness',
      'elevationOffset',
      'material',
    },
    ArchitectTool.siteFence: {
      'preset',
      'height',
      'thickness',
      'plinthHeight',
      'pierSize',
      'pierSpacing',
      'elevationOffset',
    },
    ArchitectTool.vegetation: {
      'species',
      'crownDiameter',
      'height',
      'hedgeWidth',
      'elevationOffset',
    },
    ArchitectTool.terrain: {
      'elevation',
      'isFlatPad',
      'isHole',
      'closed',
      'isMajor',
    },
    ArchitectTool.terrainPad: {'edgeTransition', 'slopeRatio'},
    ArchitectTool.contour: {
      'elevation',
      'rawAbsoluteElevation',
      'closed',
      'isMajor',
    },
  };

  static const _collections = <String, ArchitectTool>{
    'walls': ArchitectTool.wall,
    'doors': ArchitectTool.door,
    'windows': ArchitectTool.window,
    'columns': ArchitectTool.column,
    'beams': ArchitectTool.beam,
    'slabs': ArchitectTool.slab,
    'ceilings': ArchitectTool.ceiling,
    'roofs': ArchitectTool.roof,
    'openings': ArchitectTool.opening,
    'stairs': ArchitectTool.stair,
    'components': ArchitectTool.component,
    'zones': ArchitectTool.zone,
    'dimensions': ArchitectTool.dimension,
    'elevationMarkers': ArchitectTool.level,
    'annotations': ArchitectTool.text,
    'gridAxes': ArchitectTool.axis,
    'sections': ArchitectTool.section,
    'elevations': ArchitectTool.elevation,
    'pathways': ArchitectTool.pathway,
    'streets': ArchitectTool.street,
    'vegetation': ArchitectTool.vegetation,
    'siteFences': ArchitectTool.siteFence,
  };

  static Iterable<(ArchitectTool, Map<String, dynamic>)> _records(
    Map<String, dynamic> json,
  ) sync* {
    for (final entry in _collections.entries) {
      for (final record in (json[entry.key] as List? ?? const [])) {
        final value = record as Map<String, dynamic>;
        yield (
          entry.key == 'components' &&
                  (value['definitionId'] as String? ?? '').startsWith('service_')
              ? ArchitectTool.services
              : entry.key == 'zones' && value['kind'] == 'apartment'
              ? ArchitectTool.apartment
              : entry.value,
          value,
        );
        if (entry.value == ArchitectTool.wall) yield* _records(value);
      }
    }
    for (final key in ['existingTerrain', 'proposedTerrain']) {
      final surface = json[key] as Map<String, dynamic>?;
      if (surface != null) {
        for (final b in (surface['boundaries'] as List? ?? const [])) {
          if (b is Map<String, dynamic>) {
            yield (
              b['isFlatPad'] == true && b['isHole'] != true
                  ? ArchitectTool.terrainPad
                  : ArchitectTool.terrain,
              b,
            );
          }
        }
        for (final c in (surface['contours'] as List? ?? const [])) {
          if (c is Map<String, dynamic>) yield (ArchitectTool.terrain, c);
        }
        for (final s in (surface['spots'] as List? ?? const [])) {
          if (s is Map<String, dynamic>) yield (ArchitectTool.terrain, s);
        }
      }
    }
    for (final record in (json['cadPrimitives'] as List? ?? const [])) {
      final value = record as Map<String, dynamic>;
      final tool = switch (value['type']) {
        'rect' => ArchitectTool.cadRect,
        'circle' => ArchitectTool.cadCircle,
        'hatch' => ArchitectTool.hatch,
        'mask' => ArchitectTool.mask,
        _ => ArchitectTool.cadLine,
      };
      yield (tool, value);
    }
    for (final storey in (json['storeys'] as List? ?? const [])) {
      yield* _records(storey as Map<String, dynamic>);
    }
  }
}
